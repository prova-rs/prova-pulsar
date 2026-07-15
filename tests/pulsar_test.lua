-- Self-test for prova-pulsar: provision Pulsar standalone, then a produce/consume round-trip through
-- the docker-exec pulsar-client. Requires docker; skips otherwise. (Pulsar boot is slow — tens of s.)

local mq = prova.fixture("pulsar", Scope.File, function(ctx)
  return require("pulsar").container(ctx).client
end)

prova.group("pulsar", { requires = { "docker" } }, function(g)
  g:test("produce and consume round-trips messages", function(t)
    local client = t:use(mq)
    client:produce("prova-demo", "hello")
    client:produce("prova-demo", "world")
    local msgs = client:consume("prova-demo", { max = 2 })
    t:expect(#msgs):equals(2)
    t:expect(msgs[1]):equals("hello")
    t:expect(msgs[2]):equals("world")
  end)
end)
