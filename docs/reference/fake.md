---
title: Fake
description: "amqp.Fake in Blood: a small message broker in memory."
parent: Reference
nav_order: 5
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Fake

<a id="fake"></a>

```rust
pub struct Fake { priv shared: std.sync.Shared<std.sync.Mutex<FakeState>> }
```

A small message broker in memory. It needs no network and no RabbitMQ.

Your code gets real [`Connection`](connection.html#connection)s to it, so channels, consumers and confirms behave as they do in
production. Queues, bindings, acknowledgements, prefetch limits and dead-lettering work, for
`direct`, `fanout` and `topic` exchanges.

```rust
let fake = amqp.Fake.new()
defer fake.close()
let connection = fake.connect()?
defer connection.close()
```

What it doesn't have: `headers` exchanges and transactions, which it refuses, and time limits,
lengths, priorities and logins, which it ignores.

<h2 id="fake-new">Fake.new</h2>

```rust
pub fn Fake.new() -> Fake
```

<h2 id="fake-connect">Fake.connect</h2>

```rust
pub fn Fake.connect(f: Fake) -> Connection needs { Io } fails { Error }
```

Opens a connection. All connections of one fake see the same queues.

<h2 id="fake-ready">Fake.ready</h2>

```rust
pub fn Fake.ready(f: Fake, queue: str) -> Option<u64>
```

How many messages wait in a queue for a consumer, or `.None` if there is no such queue.

<h2 id="fake-unacked">Fake.unacked</h2>

```rust
pub fn Fake.unacked(f: Fake, queue: str) -> Option<u64>
```

How many messages of a queue are delivered but not acknowledged, or `.None` if there is no such
queue.

<h2 id="fake-disconnect">Fake.disconnect</h2>

```rust
pub fn Fake.disconnect(f: Fake)
```

Breaks all open connections, as a failing network does. New ones can be opened.

<h2 id="fake-block">Fake.block</h2>

```rust
pub fn Fake.block(f: Fake, reason: str)
```

Makes the server take no messages, as RabbitMQ does when it is short of memory, until
[`Fake.unblock`](fake.html#fake-unblock).

<h2 id="fake-unblock">Fake.unblock</h2>

```rust
pub fn Fake.unblock(f: Fake)
```

<h2 id="fake-nack-next">Fake.nack_next</h2>

```rust
pub fn Fake.nack_next(f: Fake, count: u64 = 1)
```

Refuses the next `count` messages on channels with confirms: see `Error.Nacked`.

<h2 id="fake-close">Fake.close</h2>

```rust
pub fn Fake.close(move f: Fake)
```

Close all connections to it first.

{% endraw %}
