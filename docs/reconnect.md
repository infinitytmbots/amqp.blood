---
title: Reconnect
description: "Reconnect a Blood app to RabbitMQ after a failure: with_recovery connects again with growing waits and runs your setup again."
nav_order: 6
---

# Reconnect

A connection that breaks takes its channels, consumers and temporary queues with it. `with_recovery` connects again and runs your function from the start, so that it sets everything up again:

```rust
fn work(connection: amqp.Connection) needs { amqp.Io } fails { amqp.Error } {
    let channel = connection.create_channel()?
    defer channel.close()
    set_up(channel)?
    resize_images(channel)?
}

fn work_for_ever(config: amqp.Config) needs { amqp.Io, std.sys.Stdio } fails { amqp.Error } {
    amqp.with_recovery(config, amqp.Recovery {}, { why, delay_ms =>
        std.sys.Stdio.eprintln("$why. Trying again in $delay_ms ms.")
    }) { connection => try work(connection) }?
}
```

This is the same idea as the `setup` function of `amqplib`. Nothing is declared behind your back.

- It also waits for a server that isn't up yet.
- The first wait is 0.1 seconds. Each one after it is about twice as long, up to 30 seconds. `Recovery` changes that, and `max_retries` sets an end.
- When `work` returns without an error, `with_recovery` returns too.

## What isn't tried again

It starts over after a lost connection, a call that took too long, and a consumer that the server cancelled. Other errors would only repeat, so `with_recovery` fails with them: a refused login, a virtual host that doesn't exist, a certificate that isn't trusted, and mistakes on a channel, such as a queue that exists with other settings. `Error.is_recoverable` tells which is which.

If your function should also start over after a mistake on a channel, catch `Error.ChannelClosed` inside it and open a new channel.

## Recovering deliveries and publishes

- **Consuming:** messages that weren't acknowledged come again, also those that were already handled when the connection broke. Handling a message twice must do no harm.
- **Acknowledging:** a message from before the failure can't be acknowledged afterwards. That fails with `Error.Argument`, and never hits another message.
- Use [confirms](publish.html#confirms) to track publishes. `unconfirmed()` excludes refusals. Both refused and unanswered publishes can have reached a queue, so deduplicate retries. Use mandatory publishing and check returns to detect messages that matched no queue.
