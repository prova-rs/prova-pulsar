---@meta pulsar
--- prova-pulsar — Apache Pulsar streams via docker-exec over `bin/pulsar-client` (zero native code).
--- Provisions a Pulsar standalone container and drives it with the CLI shipped in the image.
---
--- Editor-only type stub for `require("pulsar")`: it gives consumers completion and signatures and
--- ships nothing at runtime. Keep it in sync with init.lua's public API.

local pulsar = {}

--- Options accepted by `pulsar.container` (the standard containerized overrides).
---@class pulsar.ContainerOpts
---@field image? string    # override the image (default "apachepulsar/pulsar")
---@field tag? string      # override the tag (default "3.3.1")
---@field timeout? string  # readiness deadline (default "120s" — Pulsar boots slowly)
---@field network? any     # docker network handle/name to join (topology vantage)
---@field alias? string    # DNS alias on that network

--- The docker-exec `bin/pulsar-client` handle bound to a provisioned container.
---@class pulsar.Client
local Client = {}

--- Produce one message to `topic` (`bin/pulsar-client produce`). Returns self for chaining.
---@param topic string
---@param message string
---@return pulsar.Client
function Client:produce(topic, message) end

--- Options for `Client:consume`.
---@class pulsar.ConsumeOpts
---@field max? integer      # messages to read (default 1)
---@field timeout? integer  # seconds to wait for them before raising (default 30)

--- Consume up to `opts.max` (default 1) messages from `topic`, reading from the Earliest offset on a
--- fresh subscription each call (independent of prior consumes). Returns the payloads in order.
--- Raises after `opts.timeout` seconds (default 30) when fewer than `opts.max` messages arrive.
---@param topic string
---@param opts? pulsar.ConsumeOpts
---@return string[]
function Client:consume(topic, opts) end

--- No-op: the docker-exec client holds no connection; the container's lifecycle is scope-managed.
function Client:close() end

--- The provisioned Pulsar resource — the standard containerized trio with the client attached.
--- `url` is the host-vantage broker address (`pulsar://127.0.0.1:<mapped 6650>`).
---@class pulsar.Resource: prova.ContainerResource
---@field client pulsar.Client

--- Provision a Pulsar standalone container (broker 6650 — readiness + url; admin 8080), attach the
--- docker-exec client, and return the resource; teardown is tied to `ctx`. Readiness is a real
--- produce retried until it holds: the broker accepts connections before the public/default
--- namespace bundle loads, so the log line and a bare connect are false-positives. Boot is slow —
--- allow tens of seconds.
---@param ctx prova.Context
---@param opts? pulsar.ContainerOpts
---@return pulsar.Resource
function pulsar.container(ctx, opts) end

--- Attach a docker-exec client to an already-provisioned Pulsar `container` (the containerized
--- client factory; `url` and `opts` are unused — the client execs into the container).
---@param url string
---@param opts table
---@param container any  # the docker Container handle to exec into
---@return pulsar.Client
function pulsar.client(url, opts, container) end

return pulsar
