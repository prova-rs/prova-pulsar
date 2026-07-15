-- prova-pulsar — an Apache Pulsar plugin via docker-exec over `bin/pulsar-client` (zero native code).
-- Provisions a Pulsar standalone container (heavy, slow to boot) and drives it with the CLI in the
-- image, through Prova's prova.containerized + container:run SDK.
--
--   local pulsar = require("pulsar")
--   local mq = pulsar.container(ctx)          -- { client, url, container }
--   mq.client:produce("orders", "hello")
--   mq.client:consume("orders", { max = 1 })  -- { "hello" }
--
-- Readiness note: Pulsar's "messaging service is ready" log (and a bare connect) are false-positives —
-- the broker accepts connections before the public/default namespace bundle loads, racing the first
-- produce with "Namespace not found". The client factory retries a real produce until it holds.

local function make_client(container)
  -- Each consume uses a fresh subscription so it reads from Earliest independently of prior consumes.
  local sub_seq = 0

  local function pc(...)
    return container:run({ "bin/pulsar-client", ... })
  end

  local client = {}

  function client:produce(topic, message)
    pc("produce", topic, "-m", message)
    return self
  end

  -- Consume up to `max` (default 1) messages from the earliest offset. Returns the payloads. Parses
  -- pulsar-client's output, whose message lines look like `... content:<payload>`.
  function client:consume(topic, opts)
    opts = opts or {}
    sub_seq = sub_seq + 1
    local out = pc("consume", topic, "-s", "prova-sub-" .. sub_seq,
      "-n", tostring(opts.max or 1), "-p", "Earliest")
    local msgs = {}
    for line in out:gmatch("[^\n]+") do
      local content = line:match("content:(.*)")
      if content then msgs[#msgs + 1] = content end
    end
    return msgs
  end

  function client:close() end
  return client
end

local pulsar = prova.containerized{
  name = "pulsar", image = "apachepulsar/pulsar", tag = "3.3.1",
  ports = { 6650, 8080 },   -- 6650 broker (readiness + url), 8080 admin
  port = 6650,
  command = "bin/pulsar standalone",
  timeout = "120s",
  wait = { log = "messaging service is ready" },
  url = function(hp) return "pulsar://127.0.0.1:" .. hp end,
  -- The factory execs into the container; a real produce is the readiness gate (it raises with
  -- "Namespace not found" until the public/default namespace loads → prova.retry loops).
  client = function(_url, _opts, container)
    local client = make_client(container)
    client:produce("prova-readiness-probe", "ready")
    return client
  end,
}

return pulsar
