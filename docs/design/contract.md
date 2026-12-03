# Contract

This document states what `prova-pulsar` guarantees to the projects that depend on it. It is the
package's spec.

Each normative statement carries a `<!-- claim: id -->` anchor. A proof in `proofs/` names the claims
it proves with `covers`. `prova attest` fails on a claim that no passing proof covers, and `prova
specs backfill` fails on a proof that no claim backs.

## Provisioning

<!-- claim: provisions-a-resource -->
`require("pulsar").container(ctx, opts)` starts an Apache Pulsar standalone container and returns a
table with three fields: `client`, `url` and `container`.

<!-- claim: ready-when-returned -->
`container` returns a broker that is ready: the first message a test produces is accepted, with no
wait or retry in the test. Pulsar is slow to start, so the wait allows 120 seconds.

Two waits make that true. Prova waits for Pulsar's "messaging service is ready" log line, and the
package then retries a real produce until one succeeds, because the broker can log that line before
its `public/default` namespace loads, when a produce fails with "Namespace not found". In the runs
here the namespace was always loaded by the time the log line appeared, so no proof can tell the
two waits apart; the produce guards a broker that loads its namespace late.

<!-- claim: host-url -->
`url` is `pulsar://127.0.0.1:PORT`, where `PORT` is the host port Docker mapped to the container's
broker port 6650. This is the address to hand an application under test that runs on the host.

<!-- claim: image-options -->
Without options, the package runs `apachepulsar/pulsar:3.3.1`. `opts.tag` picks another tag of the
`apachepulsar/pulsar` image. `opts.image` names a whole image reference, tag included, and replaces
the default.

Don't pass `opts.image` and `opts.tag` together: when `opts.image` is set, prova ignores `opts.tag`
and pulls the image's `latest` tag.

Teardown is Prova's: the container is tied to `ctx`, and `prova.containerized` removes it when the
fixture's scope ends.

## The client

The client runs `bin/pulsar-client` inside the container, so it needs nothing installed on the host.
A bare topic name such as `orders` means `persistent://public/default/orders`.

<!-- claim: produce -->
`client:produce(topic, message)` publishes `message` to the topic, creating the topic if needed, and
returns the client.

<!-- claim: consume-earliest -->
`client:consume(topic, opts)` reads up to `opts.max` messages, 1 by default, from the start of the
topic, and returns their payloads as a list of strings in the order they were produced.

<!-- claim: consume-bounded -->
`client:consume` waits at most `opts.timeout` seconds, 30 by default, for its messages. When fewer
than `opts.max` messages arrive in that time, it raises an error that names the topic, the count it
waited for and the bound, rather than blocking.

<!-- claim: consume-independent -->
Each `client:consume` call uses a new subscription, so a second call reads the same messages again
from the start rather than continuing where the first stopped.
