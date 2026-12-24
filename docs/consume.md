---
title: Consume
description: "Consume RabbitMQ messages in Blood: acknowledge, reject and requeue, set prefetch limits, and serve many queues from one channel."
nav_order: 5
---

# Consume

```rust
fn resize_images(channel: amqp.Channel) needs { amqp.Io } fails { amqp.Error } {
    channel.queue_declare("images")?
    // At most ten images at a time wait here.
    channel.qos(10)?
    let consumer = channel.consume("images")?
    while consumer.next()? is .Some(message) {
        if resize(message.body) { channel.ack(message)? } else { channel.reject(message, false)? }
    }
}
```

`next` waits for a message, and `next_timeout(ms)` waits only so long. After `channel.cancel(consumer.tag())`, `next` drains any deliveries already buffered for that consumer and then returns `.None`. Reusing the tag starts a separate consumer. The old handle can never read its deliveries.

The server can cancel a consumer too, for example because the queue was deleted. Then `next` fails with `Error.ConsumerCancelled`, so that your app doesn't stop working without a word. [`with_recovery`](reconnect.html) starts over in that case.

## Say what became of each message

| | |
|---|---|
| `ack(message)` | handled, forget it |
| `reject(message)` | deliver it again, maybe at once |
| `reject(message, false)` | drop it, or send it to the queue's dead-letter exchange |
| `nack(message, options)` | like `reject`, and can include all earlier messages |

A message without an answer is delivered again when its channel or connection closes. So the same message can come twice, with `redelivered` set. 
An answer may take half an hour by default. What happens then depends on the server: RabbitMQ 4.3 and later cancel the consumer, and only for quorum queues. Older ones close the channel. The argument `x-consumer-timeout` changes the time.

With `ConsumeOptions { no_ack: true }` the server needs no answers. That is faster, but messages are lost if your app stops.

## Prefetch

`qos(count)` limits how many unanswered messages each consumer has. Always set it: otherwise the server sends the whole queue, and your app has to hold it in memory.

`qos(count, true)` is one limit for all consumers of the channel together.

{: .warning }
> RabbitMQ is phasing the limit for a whole channel out. From 4.3 it counts for each consumer instead, and nothing reports that. `deprecated_features.permit.global_qos = true` in the server's configuration brings it back for now. Quorum queues don't work with it at all: the server closes the connection with code 540.
>
> To limit the work of a whole app, count it in the app, or use one consumer for each channel.

## Many queues, one task

A consumer's `next` only sees its own queue. `next_event` takes the messages of all consumers of the channel, in the order they arrive:

```rust
fn serve(channel: amqp.Channel, queues: Vec<str>) needs { amqp.Io } fails { amqp.Error } {
    channel.qos(50)?
    for queue in queues { let _ = channel.consume(queue, amqp.ConsumeOptions { consumer_tag: queue.clone() })? }
    while channel.next_event(1000)? is .Some(event) {
        match event {
            .Delivery(message) => {
                handle(message.consumer_tag, message.body)
                channel.ack(message)?
            },
            .Cancelled { consumer_tag } => fail .Argument("the queue ${consumer_tag} is gone"),
        }
    }
}
```

This one stops when nothing has come for a second.

## Many tasks, one queue

Tasks can call `next` on the same consumer. Each message goes to one of them.

```rust
fn resize_in_parallel(channel: amqp.Channel) needs { amqp.Io, std.tasks.Tasks } fails { amqp.Error } {
    channel.qos(8)?
    let consumer = channel.consume("images")?
    let _ = all { resize_next(channel, consumer)?, resize_next(channel, consumer)?, resize_next(channel, consumer)?, resize_next(channel, consumer)? }
}

fn resize_next(channel: amqp.Channel, consumer: amqp.Consumer) needs { amqp.Io } fails { amqp.Error } {
    while consumer.next()? is .Some(message) {
        if resize(message.body) { channel.ack(message)? } else { channel.reject(message, false)? }
    }
}
```

## Take a single message

`channel.get(queue)` returns a message or `.None`, without a consumer. It takes a round trip for each message, so it doesn't suit a queue with many.
