---
title: Publish
description: "Publish RabbitMQ messages from Blood with properties and headers, wait for publisher confirms, and handle returned messages."
nav_order: 4
---

# Publish

```rust
fn place_order(channel: amqp.Channel, order: str) needs { amqp.Io } fails { amqp.Error } {
    channel.confirm_select()?
    channel.publish("shop", "order.placed", order, amqp.Properties { delivery_mode: .Some(.Persistent) })?
    channel.wait_for_confirms()?
}
```

The arguments are the exchange, the routing key and the body, which is text or bytes. The exchange `""` hands a message straight to the queue that is called like the routing key.

`publish` alone returns once the message has left your machine. A broken connection can leave the outcome unknown. If the exchange doesn't exist, a later call reports the channel error.

## Confirms

Open a channel with `connection.create_confirm_channel()?` or call `channel.confirm_select()?` before publishing. Without confirms, `publish` returns 0 and both waits fail with `Error.Argument`.

`wait_for_confirms` waits for all publications through the start of the call and reports each new refusal once. `wait_for_confirm(number)` rejects zero and numbers that haven't been issued. A repeated lookup still reports a refusal, even after a batch wait. The channel remembers the last 4,096 reported refusals. Older lookups can fail with `Error.Argument`.

Messages are numbered from 1 on each channel. `publish` returns the number, `wait_for_confirm(number)` waits for one, and `unconfirmed()` lists those without an answer. A refusal counts as an answer. After a lost connection, check individual results to include refusals in the retry list. Use a dedicated channel for each publishing task so another task cannot consume a batch result or a return.

This example assumes the exchange and bindings exist and the consumers deduplicate by order ID.

```rust
fn publish_safely(channel: amqp.Channel, orders: Vec<str>) -> Vec<str> needs { amqp.Io } fails { amqp.Error } {
    let numbers: Vec<u64> = []
    let sent: Result<(), amqp.Error> = try {
        channel.confirm_select()?
        for order in orders { numbers.push(channel.publish("shop", "order.placed", order)?) }
        channel.wait_for_confirms()?
        .Ok(())
    } catch { e => .Err(e) }
    match sent {
        .Ok(_) => [],
        // Some queues may already have accepted a refused publish. Deduplicate by order ID.
        .Err(.Nacked(refused)) => [orders[i].clone() for i in 0..orders.len() if refused.contains(numbers[i])],
        .Err(e) if e.is_connection_lost() => {
            let retry: Vec<str> = []
            for i in 0..orders.len() {
                if i >= numbers.len() || (try channel.wait_for_confirm(numbers[i])) is .Err(_) {
                    retry.push(orders[i].clone())
                }
            }
            retry
        },
        .Err(e) => fail e.clone(),
    }
}
```

**Retrying can create duplicates.** If one destination queue refuses a message, another may already have accepted it. An unanswered message may also have arrived. Keep a stable order ID across retries and have consumers record it with their work. Setting `message_id` alone does not deduplicate deliveries.

## Messages that nobody wants

The server drops a message that fits no queue, and confirms it. To get it back, publish it as mandatory. Check returns after waiting for confirms.

```rust
fn publish_or_fail(channel: amqp.Channel, key: str, body: str) -> bool needs { amqp.Io } fails { amqp.Error } {
    channel.confirm_select()?
    channel.publish("shop", key, body, amqp.Properties {}, true)?
    channel.wait_for_confirms()?
    channel.take_returns()?.is_empty()
}
```

## Properties

All fields of `Properties` are optional: `content_type`, `content_encoding`, `headers`, `delivery_mode`, `priority`, `correlation_id`, `reply_to`, `expiration`, `message_id`, `timestamp`, `kind`, `user_id` and `app_id`. AMQP calls `kind` "type". `expiration` is milliseconds as text, such as `"60000"`.

Headers are a `Table`, like the arguments of a queue. RabbitMQ sorts them by name.

## Transactions

`tx_select`, `tx_commit` and `tx_rollback` are there for code that needs them. Confirms are much faster.
