-- Self-test for prova-pulsar: provision Pulsar standalone, then prove each claim in
-- docs/design/contract.md through the docker-exec client, the way a consumer uses it. Requires
-- docker; skips otherwise. Pulsar takes tens of seconds to start.
--
-- Each proof names the claims it proves with `covers`, so `prova attest` can check that every claim
-- was proven and `prova specs backfill` that every proof is backed by a claim.

local pulsar = require("pulsar")
local C = "docs/design/contract.md#"
local DOCKER = { "docker" }

local mq = prova.fixture("pulsar", Scope.File, function(ctx)
  return pulsar.container(ctx)
end)

prova.test("container returns a client, a url and the container, ready to produce", {
  requires = DOCKER,
  covers = { C .. "provisions-a-resource", C .. "ready-when-returned" },
}, function(t)
  local r = t:use(mq)
  t:expect(type(r.client)):equals("table")
  t:expect(type(r.url)):equals("string")
  t:expect(r.container):never():is_nil()
  -- The first produce after container() returns, with no wait or retry of our own, on a topic in
  -- the public/default namespace that the readiness race is about.
  t:expect(r.client:produce("first-contact", "hello")):equals(r.client)
end)

prova.test("the url is the host's mapped broker port", {
  requires = DOCKER,
  covers = { C .. "host-url" },
}, function(t)
  local r = t:use(mq)
  local port = r.url:match("^pulsar://127%.0%.0%.1:(%d+)$")
  t:expect(port, "url is pulsar://127.0.0.1:PORT"):never():is_nil()
  t:expect(tonumber(port)):equals(tonumber(r.container:host_port(6650)))
end)

prova.test("produce and consume round-trip messages in order, one by default", {
  requires = DOCKER,
  covers = { C .. "produce", C .. "consume-earliest" },
}, function(t)
  local c = t:use(mq).client
  c:produce("orders", "first")
  c:produce("orders", "second words")
  c:produce("orders", "third")

  local one = c:consume("orders")
  t:expect(#one, "max defaults to 1"):equals(1)
  t:expect(one[1]):equals("first")

  local all = c:consume("orders", { max = 3 })
  t:expect(#all):equals(3)
  t:expect(all[1]):equals("first")
  t:expect(all[2]):equals("second words")
  t:expect(all[3]):equals("third")

  -- A full topic name names the same topic.
  local full = c:consume("persistent://public/default/orders", { max = 1 })
  t:expect(full[1]):equals("first")
end)

prova.test("each consume starts from the beginning with its own subscription", {
  requires = DOCKER,
  covers = { C .. "consume-independent" },
}, function(t)
  local c = t:use(mq).client
  c:produce("replay", "a")
  c:produce("replay", "b")
  local first = c:consume("replay", { max = 2 })
  local second = c:consume("replay", { max = 2 })
  t:expect(first[1]):equals("a")
  t:expect(second[1], "the second call reads from the start again"):equals("a")
  t:expect(second[2]):equals("b")
end)

prova.test("consume past what the topic holds raises at its bound instead of blocking", {
  requires = DOCKER,
  covers = { C .. "consume-bounded" },
}, function(t)
  local c = t:use(mq).client
  c:produce("sparse", "only")
  local started = os.time()
  local ok, err = pcall(function() return c:consume("sparse", { max = 2, timeout = 5 }) end)
  t:expect(ok, "asking for more than the topic holds fails"):is_false()
  t:expect(tostring(err)):contains("timed out after 5s")
  t:expect(tostring(err)):contains("sparse")
  -- The bound is the one asked for, not the 30-second default (JVM start adds a few seconds).
  t:expect(os.time() - started < 25, "returned near its 5s bound"):is_true()
end)

prova.test("the default is apachepulsar/pulsar:3.3.1; opts.tag and opts.image choose another", {
  requires = DOCKER,
  covers = { C .. "image-options" },
}, function(t)
  local function version(r)
    return r.container:run({ "bin/pulsar", "version" })
  end
  t:expect(version(t:use(mq))):contains("3.3.1")

  local by_tag = pulsar.container(t, { tag = "3.3.2" })
  t:expect(version(by_tag)):contains("3.3.2")
  t:expect(by_tag.client:produce("tagged", "ok")):equals(by_tag.client)

  local by_image = pulsar.container(t, { image = "apachepulsar/pulsar:3.3.2" })
  t:expect(version(by_image)):contains("3.3.2")
end)
