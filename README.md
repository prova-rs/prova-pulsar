# prova-pulsar

A stream resource plugin for [Prova](https://github.com/prova-rs/prova) — Apache Pulsar streams — docker-exec over pulsar-client, zero native code.

A **docker-exec** plugin: zero native code. It provisions an ephemeral `apachepulsar/pulsar` container, waits
for readiness, and drives the CLI already in the image (`pulsar-client`) — all through Prova's
`prova.containerized` + `container:run` SDK.

## Use it

Declare the plugin in your `prova.toml`:

```toml
[plugins]
pulsar = "prova-rs/prova-pulsar@v1"   # org/repo shorthand (fetched, pinned, cached)
```

Then in a test:

```lua
local pulsar = require("pulsar")

local resource = prova.fixture("pulsar", Scope.File, function(ctx)
  return pulsar.container(ctx)          -- provisions, waits, attaches a client, ties teardown
end)

prova.group("example", { requires = { "docker" } }, function(g)
  g:test("does the thing", function(t)
    local r = t:use(resource)
    -- r.client:...   -- drive it
    t:expect(r.url):matches("^pulsar://")
  end)
end)
```

Hand `r.url` (a `pulsar://…` endpoint) to the app under test via its env, and assert the effect
either through the app's API (black-box) or directly with the client here.

## API

`pulsar.container(ctx, opts?)` → `{ client, url, container }`

- `url` — `pulsar://127.0.0.1:<port>`, the endpoint for the app under test.
- `container` — the Docker handle (`:host_port`, `:run`, `:logs`, …).
- `client` — the docker-exec client (implement its methods in `pulsar.lua`).

`opts`: `image`, `tag` (default `3.3.1`), `timeout` — the `prova.containerized` options.

## Requirements

Docker at test time. Gate tests with `requires = { "docker" }` so they skip cleanly where the daemon
is absent.

## Develop

```bash
prova                       # runs tests/ against ./pulsar.lua (needs Docker)
prova plugin lint pulsar.lua
```

MIT licensed.
