---
title: Channel
description: "amqp.Channel in Blood: a channel of a Connection: the place to declare, publish and consume."
parent: Reference
nav_order: 1
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Channel

<a id="channel"></a>

```rust
pub struct Channel {
    // private fields
}
```

A channel of a [`Connection`](connection.html#connection): the place to declare, publish and consume.

The server closes a channel when a call on it goes wrong, for example when a queue doesn't exist.
The call fails with `Error.ChannelClosed`, and so does every later one. Then open a new channel:
the connection and its other channels go on.

Tasks can share a channel, but one for each is simpler and faster.

<h2 id="channel-close">Channel.close</h2>

```rust
pub fn Channel.close(move ch: Channel) needs { Io }
```

Closes the channel. The server puts messages that weren't acknowledged back into their queues.

<h2 id="channel-is-open">Channel.is_open</h2>

```rust
pub fn Channel.is_open(ch: Channel) -> bool
```

True until the channel or its connection is closed or lost.

<h2 id="channel-queue-declare">Channel.queue_declare</h2>

```rust
pub fn Channel.queue_declare(ch: Channel, queue: str, options: QueueDeclareOptions = QueueDeclareOptions {}) -> QueueInfo needs { Io } fails { Error }
```

Creates a queue, unless it is there already. An existing one must have the same settings.

With an empty name, the server chooses one: see `QueueInfo.name`.

<h2 id="channel-queue-declare-passive">Channel.queue_declare_passive</h2>

```rust
pub fn Channel.queue_declare_passive(ch: Channel, queue: str) -> QueueInfo needs { Io } fails { Error }
```

Looks at a queue. If it doesn't exist, this fails and the server closes the channel.

<h2 id="channel-queue-bind">Channel.queue_bind</h2>

```rust
pub fn Channel.queue_bind(ch: Channel, queue: str, exchange: str, routing_key: str, arguments: Table = Table.new()) needs { Io } fails { Error }
```

Sends messages from an exchange to a queue, if their routing key fits.

<h2 id="channel-queue-unbind">Channel.queue_unbind</h2>

```rust
pub fn Channel.queue_unbind(ch: Channel, queue: str, exchange: str, routing_key: str, arguments: Table = Table.new()) needs { Io } fails { Error }
```

Removes a binding with exactly these settings.

<h2 id="channel-queue-purge">Channel.queue_purge</h2>

```rust
pub fn Channel.queue_purge(ch: Channel, queue: str) -> u32 needs { Io } fails { Error }
```

Drops the messages in a queue that aren't delivered yet. Returns how many.

<h2 id="channel-queue-delete">Channel.queue_delete</h2>

```rust
pub fn Channel.queue_delete(ch: Channel, queue: str, options: QueueDeleteOptions = QueueDeleteOptions {}) -> u32 needs { Io } fails { Error }
```

Deletes a queue. Returns how many messages went with it. A queue that doesn't exist is no error.

<h2 id="channel-exchange-declare">Channel.exchange_declare</h2>

```rust
pub fn Channel.exchange_declare(ch: Channel, exchange: str, kind: str, options: ExchangeDeclareOptions = ExchangeDeclareOptions {}) needs { Io } fails { Error }
```

Creates an exchange, unless it is there already. An existing one must have the same settings.

`kind` is `direct`, `fanout`, `topic`, `headers`, or a type that a plugin adds.

<h2 id="channel-exchange-declare-passive">Channel.exchange_declare_passive</h2>

```rust
pub fn Channel.exchange_declare_passive(ch: Channel, exchange: str) needs { Io } fails { Error }
```

Checks that an exchange exists. If it doesn't, this fails and the server closes the channel.

<h2 id="channel-exchange-delete">Channel.exchange_delete</h2>

```rust
pub fn Channel.exchange_delete(ch: Channel, exchange: str, if_unused: bool = false) needs { Io } fails { Error }
```

Deletes an exchange. With `if_unused`, fails if it has bindings. One that doesn't exist is no error.

<h2 id="channel-exchange-bind">Channel.exchange_bind</h2>

```rust
pub fn Channel.exchange_bind(ch: Channel, destination: str, source: str, routing_key: str, arguments: Table = Table.new()) needs { Io } fails { Error }
```

Sends messages from the exchange `source` on to the exchange `destination`, if their routing key fits.

<h2 id="channel-exchange-unbind">Channel.exchange_unbind</h2>

```rust
pub fn Channel.exchange_unbind(ch: Channel, destination: str, source: str, routing_key: str, arguments: Table = Table.new()) needs { Io } fails { Error }
```

Removes a binding with exactly these settings.

<h2 id="channel-qos">Channel.qos</h2>

```rust
pub fn Channel.qos(ch: Channel, prefetch_count: u16, global: bool = false) needs { Io } fails { Error }
```

Limits how many unacknowledged messages the server sends ahead. 0 means no limit.

It counts for each consumer that is started on the channel afterwards. With `global`, it is one
limit for all consumers of the channel together. A channel can have both.

RabbitMQ is phasing `global` out. From 4.3 it counts for each consumer, without a word, unless the
server's configuration has `deprecated_features.permit.global_qos = true`. Then a quorum queue
refuses to be consumed on such a channel, and the server closes the whole connection.

<h2 id="channel-consume">Channel.consume</h2>

```rust
pub fn Channel.consume(ch: Channel, queue: str, options: ConsumeOptions = ConsumeOptions {}) -> Consumer from { ch } needs { Io } fails { Error }
```

Starts to receive the messages of a queue.

Set a limit with [`Channel.qos`](channel.html#channel-qos) first: without one, the server sends everything it has.

<h2 id="channel-next-event">Channel.next_event</h2>

```rust
pub fn Channel.next_event(ch: Channel, wait_ms: u64) -> Option<ChannelEvent> needs { Io } fails { Error }
```

Waits up to `wait_ms` for a message for any consumer of this channel, in the order they arrive.
`.None` means there was none in that time.

This lets one task serve many queues. Use either this or [`Consumer.next`](consumer.html#consumer-next) on a channel, not both.

<h2 id="channel-cancel">Channel.cancel</h2>

```rust
pub fn Channel.cancel(ch: Channel, consumer_tag: str) needs { Io } fails { Error }
```

Stops a consumer, whose [`Consumer.next`](consumer.html#consumer-next) then returns `.None`. Messages it has already received can still be fetched and acknowledged.

<h2 id="channel-get">Channel.get</h2>

```rust
pub fn Channel.get(ch: Channel, queue: str, no_ack: bool = false) -> Option<Delivery> needs { Io } fails { Error }
```

Takes one message from a queue, or `.None` if it is empty. To receive many, [`Channel.consume`](channel.html#channel-consume) is
much faster.

<h2 id="channel-ack">Channel.ack</h2>

```rust
pub fn Channel.ack(ch: Channel, message: Delivery, multiple: bool = false) needs { Io } fails { Error }
```

Tells the server that a message is handled, so it can forget it. With `multiple`, this counts for
all earlier messages of the channel too.

Acknowledge each message once, on the channel it came from, and only if it was asked for without
`no_ack`. The server closes the channel otherwise.

<h2 id="channel-nack">Channel.nack</h2>

```rust
pub fn Channel.nack(ch: Channel, message: Delivery, options: NackOptions = NackOptions {}) needs { Io } fails { Error }
```

Refuses a message, and maybe earlier ones.

<h2 id="channel-reject">Channel.reject</h2>

```rust
pub fn Channel.reject(ch: Channel, message: Delivery, requeue: bool = true) needs { Io } fails { Error }
```

Refuses one message. With `requeue`, the server delivers it again, maybe at once and to the same
consumer. Without, it goes to the queue's dead-letter exchange, or is dropped.

<h2 id="channel-publish">Channel.publish</h2>

```rust
pub fn Channel.publish(ch: Channel, exchange: str, routing_key: str, body: [u8], properties: Properties = Properties {}, mandatory: bool = false) -> u64 needs { Io } fails { Error }
```

Sends a message to an exchange, which hands it to the queues whose bindings fit `routing_key`.

The empty exchange name stands for the default exchange, which hands a message to the queue that
is called like the routing key.

Returns once the message has left. That says nothing about its arrival: for that, call
[`Channel.confirm_select`](channel.html#channel-confirm-select) first, and [`Channel.wait_for_confirms`](channel.html#channel-wait-for-confirms) afterwards. Then the messages
are numbered from 1, and this returns the number. Without confirms it returns 0.

With `mandatory`, a message that no queue wants comes back: see [`Channel.take_returns`](channel.html#channel-take-returns).
Otherwise the server drops it.

While the server takes no messages, this waits, and fails with `Error.Blocked` when time runs
out. A failure with `Error.Timeout` means that the message may still arrive.

<h2 id="channel-confirm-select">Channel.confirm_select</h2>

```rust
pub fn Channel.confirm_select(ch: Channel) needs { Io } fails { Error }
```

Makes the server answer for every message published on this channel from now on.

<h2 id="channel-wait-for-confirms">Channel.wait_for_confirms</h2>

```rust
pub fn Channel.wait_for_confirms(ch: Channel) needs { Io } fails { Error }
```

Waits until the server has answered for every message published on this channel so far. It answers
once a message is stored as safely as its queue and `delivery_mode` ask for.

Requires [`Channel.confirm_select`](channel.html#channel-confirm-select). Reports each new refusal once with `Error.Nacked`.
A refused publish may still have reached some queues. After a connection failure, check
individual results and [`Channel.unconfirmed`](channel.html#channel-unconfirmed) before deciding what to retry.

<h2 id="channel-wait-for-confirm">Channel.wait_for_confirm</h2>

```rust
pub fn Channel.wait_for_confirm(ch: Channel, tag: u64) needs { Io } fails { Error }
```

Waits for one message by the positive number returned by [`Channel.publish`](channel.html#channel-publish) on this
channel. Repeated waits preserve a refusal, including after a batch wait. The channel
keeps the last 4096 reported refusals. Older results can fail with `Error.Argument`.

<h2 id="channel-unconfirmed">Channel.unconfirmed</h2>

```rust
pub fn Channel.unconfirmed(ch: Channel) -> Vec<u64>
```

The numbers of the messages that the server hasn't answered for. This also works after the channel
or connection broke. Some may have arrived. Refusals are answers and are excluded.

<h2 id="channel-take-returns">Channel.take_returns</h2>

```rust
pub fn Channel.take_returns(ch: Channel) -> Vec<Return> needs { Io } fails { Error }
```

Takes the mandatory messages that came back so far because no queue wanted them.

The server sends a message back before it confirms it. So after [`Channel.wait_for_confirms`](channel.html#channel-wait-for-confirms),
this has all of them.

<h2 id="channel-tx-select">Channel.tx_select</h2>

```rust
pub fn Channel.tx_select(ch: Channel) needs { Io } fails { Error }
```

Makes publishing and acknowledging on this channel wait for [`Channel.tx_commit`](channel.html#channel-tx-commit). Confirms are
much faster, and a channel can't have both.

<h2 id="channel-tx-commit">Channel.tx_commit</h2>

```rust
pub fn Channel.tx_commit(ch: Channel) needs { Io } fails { Error }
```

Makes everything since the last commit count, and starts the next transaction.

<h2 id="channel-tx-rollback">Channel.tx_rollback</h2>

```rust
pub fn Channel.tx_rollback(ch: Channel) needs { Io } fails { Error }
```

Drops everything since the last commit, and starts the next transaction.

<h2 id="channelevent">ChannelEvent</h2>

```rust
@derive(Eq, Show)
pub enum ChannelEvent {
    /// A message for one of the channel's consumers. Its `consumer_tag` tells for which.
    Delivery(Delivery),
    /// The server cancelled a consumer, for example because its queue was deleted.
    Cancelled { consumer_tag: str },
}
```

What [`Channel.next_event`](channel.html#channel-next-event) reports.

<h2 id="queuedeclareoptions">QueueDeclareOptions</h2>

```rust
@derive(Eq, Show)
pub struct QueueDeclareOptions {
    /// The queue survives a restart of the server. From RabbitMQ 4.3, one that doesn't has to be
    /// `exclusive`.
    pub durable: bool = true,
    /// Only this connection can use the queue, and it is deleted with the connection.
    pub exclusive: bool = false,
    /// The queue is deleted once its last consumer is gone.
    pub auto_delete: bool = false,
    /// More settings, such as `x-queue-type`, `x-message-ttl` or `x-dead-letter-exchange`.
    pub arguments: Table = Table.new(),
}
```

Settings of a new queue.

<h2 id="queueinfo">QueueInfo</h2>

```rust
@derive(Eq, Show)
pub struct QueueInfo {
    /// Its name, which the server chose if you didn't.
    pub name: str,
    /// Messages that are ready to be delivered.
    pub message_count: u32,
    pub consumer_count: u32,
}
```

A queue, as the server sees it.

<h2 id="queuedeleteoptions">QueueDeleteOptions</h2>

```rust
@derive(Copy, Eq, Show)
pub struct QueueDeleteOptions {
    /// Fail if the queue has consumers.
    pub if_unused: bool = false,
    /// Fail if the queue has messages.
    pub if_empty: bool = false,
}
```

<h2 id="exchangedeclareoptions">ExchangeDeclareOptions</h2>

```rust
@derive(Eq, Show)
pub struct ExchangeDeclareOptions {
    /// The exchange survives a restart of the server.
    pub durable: bool = true,
    /// The exchange is deleted once its last binding is gone.
    pub auto_delete: bool = false,
    /// Only other exchanges can publish to it.
    pub internal: bool = false,
    /// More settings, such as `alternate-exchange`.
    pub arguments: Table = Table.new(),
}
```

Settings of a new exchange.

<h2 id="consumeoptions">ConsumeOptions</h2>

```rust
@derive(Eq, Show)
pub struct ConsumeOptions {
    /// Names the consumer. The server chooses if this is empty.
    pub consumer_tag: str = "",
    /// The server counts messages as handled once it has sent them, so they are lost if you fail.
    pub no_ack: bool = false,
    /// Fail if the queue has another consumer, and keep others away.
    pub exclusive: bool = false,
    /// More settings, such as `x-priority`.
    pub arguments: Table = Table.new(),
}
```

{% endraw %}
