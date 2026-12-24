---
title: Consumer
description: "amqp.Consumer in Blood: receives the messages of one queue."
parent: Reference
nav_order: 3
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Consumer

<a id="consumer"></a>

```rust
pub struct Consumer { priv channel: view Channel, priv tag: str, priv generation: u64 }
```

Receives the messages of one queue. Made by [`Channel.consume`](channel.html#channel-consume).

<h2 id="consumer-tag">Consumer.tag</h2>

```rust
pub fn Consumer.tag(c: Consumer) -> str from {}
```

The name to [`Channel.cancel`](channel.html#channel-cancel) this consumer with.

<h2 id="consumer-next">Consumer.next</h2>

```rust
pub fn Consumer.next(c: Consumer) -> Option<Delivery> needs { Io } fails { Error }
```

Waits for the next message. `.None` means that you cancelled the consumer, and that there are no
more messages. If the server cancels it, this fails with `Error.ConsumerCancelled` after the last
message.

Acknowledge each message with [`Channel.ack`](channel.html#channel-ack) once it is handled, or refuse it.

<h2 id="consumer-next-timeout">Consumer.next_timeout</h2>

```rust
pub fn Consumer.next_timeout(c: Consumer, wait_ms: u64) -> Option<Delivery> needs { Io } fails { Error }
```

Like [`Consumer.next`](consumer.html#consumer-next), but waits at most `wait_ms`. Then `.None` can also mean that nothing came:
see [`Consumer.is_cancelled`](consumer.html#consumer-is-cancelled).

<h2 id="consumer-is-cancelled">Consumer.is_cancelled</h2>

```rust
pub fn Consumer.is_cancelled(c: Consumer) -> bool
```

True once the consumer was cancelled and all its messages are fetched.

<h2 id="nackoptions">NackOptions</h2>

```rust
@derive(Copy, Eq, Show)
pub struct NackOptions {
    /// Refuse all earlier messages of the channel too.
    pub multiple: bool = false,
    /// Deliver it again, maybe at once and to the same consumer. Without this, it goes to the queue's
    /// dead-letter exchange, or is dropped. From RabbitMQ 4.3, this doesn't count towards the delivery
    /// limit of a quorum queue, but Channel.reject does.
    pub requeue: bool = true,
}
```

{% endraw %}
