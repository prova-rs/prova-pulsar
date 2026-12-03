# prova-pulsar

An Apache Pulsar package for [Prova](https://github.com/prova-rs/prova): it provisions a broker for a
test and drives it over `pulsar-client`, with no native code.

A **docker-exec** package. It provisions an ephemeral `apachepulsar/pulsar` container, waits
for readiness, and drives the CLI already in the image (`pulsar-client`) — all through Prova's
`prova.containerized` + `container:run` SDK.

## Use it

Declare the package in your `prova.toml` (prova 0.30 or later):

```toml
[dependencies]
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

- `url`: `pulsar://127.0.0.1:PORT`, the broker endpoint for the app under test.
- `container`: the Docker handle (`:host_port`, `:run`, `:logs`, …).
- `client`: the docker-exec client, typed in `library/pulsar.lua`:
  - `client:produce(topic, message)` → the client
  - `client:consume(topic, { max?, timeout? })` → `max` payloads (default 1), read from the start of
    the topic with a new subscription each call; raises after `timeout` seconds (default 30) if fewer
    arrive

`opts`: `tag` (default `3.3.1`), `image` (a whole reference such as `apachepulsar/pulsar:3.3.2`),
and `timeout` (default `120s`), the `prova.containerized` options. Don't combine `image` and `tag`:
prova ignores `tag` when `image` is set.

The full contract is [`docs/design/contract.md`](docs/design/contract.md).

## Requirements

Docker at test time. Gate tests with `requires = { "docker" }` so they skip cleanly where the daemon
is absent.

## Design

The package's contract lives in [`docs/design/contract.md`](docs/design/contract.md), declared as
Prova's spec source in `prova.toml`. Each normative statement there carries a `<!-- claim: id -->`
anchor, and each proof in `proofs/` names the claims it proves with `covers`. CI fails if a claim
has no passing proof, or a proof has no claim.

## Develop

```bash
prova                        # run proofs/ against ./init.lua (needs Docker)
prova package lint init.lua  # check the namespacing grammar
prova attest                 # every claim proven by a proof that passed in the last run
prova specs backfill         # every proof backed by a claim
```

When you change the API, update the contract first, then the proof that covers the claim, then the
code.

MIT licensed.
