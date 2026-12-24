---
title: Queues and exchanges
description: "Declare, bind and delete RabbitMQ queues and exchanges in Blood, with dead-letter exchanges, message TTL and quorum queues."
nav_order: 3
---

# Queues and exchanges

Messages are published to an exchange, which hands them to the queues bound to it.

```rust
fn set_up(channel: amqp.Channel) needs { amqp.Io } fails { amqp.Error } {
    channel.exchange_declare("shop", "topic")?
    channel.exchange_declare("shop.failed", "fanout")?
    let arguments = amqp.Table.new().with("x-queue-type", "quorum").with("x-dead-letter-exchange", "shop.failed")
    channel.queue_declare("orders", amqp.QueueDeclareOptions { arguments })?
    channel.queue_bind("orders", "shop", "order.*")?
}
```

Declaring something that is already there does nothing, if the settings are the same. Otherwise it fails with code 406.

Queues and exchanges are durable unless you say otherwise: they survive a restart of the server. Messages only do if they are published with `delivery_mode: .Some(.Persistent)`.

## Arguments

Numbers need a type, such as `60_000i32`.

| Argument of a queue | |
|---|---|
| `x-queue-type` | `classic`, `quorum` or `stream` |
| `x-message-ttl` | how long messages may wait, in milliseconds |
| `x-expires` | delete the queue when nobody used it for this long, in milliseconds |
| `x-dead-letter-exchange`, `x-dead-letter-routing-key` | where refused and expired messages go |
| `x-max-length`, `x-overflow` | how many messages it holds, and what happens with more |
| `x-max-priority` | the highest priority messages can have, for classic queues. Quorum queues have priorities anyway |
| `x-single-active-consumer` | only one consumer gets messages at a time |
| `x-delivery-limit` | how often a quorum queue delivers a message again after a failure, 20 by default |

An exchange has `alternate-exchange`, for messages that fit no binding. [RabbitMQ's documentation](https://www.rabbitmq.com/docs/queues#optional-arguments) explains them all.

## Temporary queues

With an empty name, the server chooses one. An exclusive queue belongs to its connection, and goes away with it.

```rust
fn listen(channel: amqp.Channel, pattern: str) -> amqp.Consumer from { channel } needs { amqp.Io } fails { amqp.Error } {
    let queue = channel.queue_declare("", amqp.QueueDeclareOptions { exclusive: true, durable: false })?.name
    channel.queue_bind(queue, "shop", pattern)?
    channel.consume(queue)?
}
```

## What RabbitMQ 4 changed

- **Mirrored classic queues** are gone since 4.0. Use quorum queues to keep copies on several servers.
- **Temporary queues must be exclusive** since 4.3. A queue with `durable: false` alone is refused.
- **Messages** may have 16 MiB by default since 4.0. The server's `max_message_size` changes that.
- **The delivery limit** of quorum queues counts `reject` with `requeue`, but since 4.3 not `nack`. So use `reject` for messages that your code fails on.
- **The prefetch limit for a whole channel** is on its way out: see [Consume](consume.html#prefetch).

## Look without creating

`queue_declare_passive` returns how many messages and consumers a queue has. If there is no such queue, the server closes the channel, so use one just for this:

```rust
fn has_queue(connection: amqp.Connection, name: str) -> bool needs { amqp.Io } fails { amqp.Error } {
    let channel = connection.create_channel()?
    defer channel.close()
    match (try channel.queue_declare_passive(name)) {
        .Ok(_) => true,
        .Err(.ChannelClosed(why)) if why.code == 404 => false,
        .Err(e) => fail e.clone(),
    }
}
```
