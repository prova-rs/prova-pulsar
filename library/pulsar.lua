---@meta pulsar
--- LuaCATS annotations for the `pulsar` Prova plugin — the consumer-facing contract for
--- `local pulsar = require("pulsar")`. prova syncs this into a project's `annotations/` so
--- `require("pulsar")` resolves by module name. Keep in step with `../pulsar.lua`.

---A docker-exec Pulsar client (drives `pulsar-client` inside the container).
---@class pulsar.Client
local Client = {}

---Produce a single message to a topic.
---@param topic string
---@param message string
---@return pulsar.Client self
function Client:produce(topic, message) end

---Consume up to `max` (default 1) messages from the earliest offset. Returns the payloads.
---@param topic string
---@param opts { max?: integer }?
---@return string[] messages
function Client:consume(topic, opts) end

---No-op; the container teardown reaps everything.
function Client:close() end

---The provisioned Pulsar: `{ client, url, container }`.
---@class pulsar.Resource
---@field client pulsar.Client the client to drive Pulsar
---@field url string the `pulsar://…` endpoint for the app under test
---@field container prova.Container the raw container (host_port, logs, run, exec, stop)

---@class pulsar
local pulsar = {}

---Provision an ephemeral Pulsar standalone broker and return the resource. Teardown is tied to `ctx`.
---@param ctx prova.Context
---@param opts table? image/tag/port overrides
---@return pulsar.Resource
function pulsar.container(ctx, opts) end

return pulsar
