---
title: Package
description: "Reference for amqp in Blood: Io, DeliveryMode, Properties, Delivery, Return, Recovery."
parent: Reference
nav_order: 9
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Package

<h2 id="io">Io</h2>

```rust
pub bundle Io = {
    std.sys.Net,
    tls.Tls,
    std.sys.Dns,
    std.sys.Poll,
    std.sys.Clock,
    std.sys.Random,
    std.sys.TlsRoots,
    std.sys.Fs,
}
```

Everything a call to a server may use. Write `needs { amqp.Io }` on functions that make calls.

`std.sys.Host` provides all of it but `tls.Tls`. For that, add `tls.awslc.Sys, tls.awslc.Live`,
`tls.Unaudited`, or `tls.Disabled` if nothing uses TLS.

<h2 id="deliverymode">DeliveryMode</h2>

```rust
@derive(Copy, Eq, Show)
pub enum DeliveryMode {
    /// Kept in memory where possible, and lost in a restart.
    Transient,
    /// Written to disk, if the queue is durable.
    Persistent,
}
```

Whether a message survives a restart of the server.

<h2 id="properties">Properties</h2>

```rust
@derive(Eq, Show)
pub struct Properties {
    /// Such as `application/json`.
    pub content_type: Option<str> = .None,
    /// Such as `gzip`. Nothing is compressed for you.
    pub content_encoding: Option<str> = .None,
    pub headers: Table = Table.new(),
    pub delivery_mode: Option<DeliveryMode> = .None,
    /// Only counts in a queue declared with `x-max-priority`.
    pub priority: Option<u8> = .None,
    /// Tells which request a reply belongs to.
    pub correlation_id: Option<str> = .None,
    /// The queue to answer to.
    pub reply_to: Option<str> = .None,
    /// How long the message may wait in a queue: milliseconds, as text.
    pub expiration: Option<str> = .None,
    pub message_id: Option<str> = .None,
    /// Seconds since 1970.
    pub timestamp: Option<u64> = .None,
    /// What kind of message this is, in your own terms.
    pub kind: Option<str> = .None,
    /// RabbitMQ refuses the message if this isn't the name you logged in with.
    pub user_id: Option<str> = .None,
    pub app_id: Option<str> = .None,
}
```

What travels with a message besides its body. All of it is optional.

<h2 id="delivery">Delivery</h2>

```rust
@derive(Eq)
pub struct Delivery {
    /// The consumer it is for. Empty for a message from Channel.get.
    pub consumer_tag: str,
    /// The message's number on its channel.
    pub delivery_tag: u64,
    /// True if it was delivered before, so it may have been handled already.
    pub redelivered: bool,
    /// Where it was published. Empty for the default exchange.
    pub exchange: str,
    pub routing_key: str,
    pub properties: Properties,
    pub body: Vec<u8>,
    /// How many messages are left in the queue. Only Channel.get knows.
    pub message_count: Option<u32> = .None,
    /// Which channel it came from. No other can acknowledge it.
    pub channel_id: u64 = 0,
}
```

A message from a queue.

Names and text that aren't valid UTF-8 have the bad parts replaced with U+FFFD.

<h2 id="return">Return</h2>

```rust
@derive(Eq)
pub struct Return {
    /// 312 if there was no queue to route it to.
    pub code: u16,
    pub text: str,
    pub exchange: str,
    pub routing_key: str,
    pub properties: Properties,
    pub body: Vec<u8>,
}
```

A mandatory message that no queue wanted.

<h2 id="recovery">Recovery</h2>

```rust
@derive(Copy, Eq, Show)
pub struct Recovery {
    /// The first wait. Each one after it is twice as long, give or take a fifth, so that not all
    /// clients of a restarted server come back at once.
    pub initial_delay_ms: u64 = 100,
    /// The longest wait. A connection that held for longer than this starts over with the shortest one.
    pub max_delay_ms: u64 = 30_000,
    /// How many times in a row to try again before giving up. `.None` means forever.
    pub max_retries: Option<u64> = .None,
}
```

How long [`with_recovery`](package.html#with-recovery) waits before it connects again.

<h2 id="with-recovery">with_recovery</h2>

```rust
pub fn with_recovery<T>(config: Config, recovery: Recovery, on_retry: |Error, u64| -> () from { on_retry }, session: |Connection| -> Result<T, Error> from { session } fails E) -> T needs { Io } fails { Error, E }
```

Connects, runs `session` with the connection, and does both again when the connection is lost.

`session` declares, binds and consumes everything it needs, and works until it is done or a call
fails. After a failure nothing is left of its channels and consumers, so it simply starts from the
top. The server delivers messages again that weren't acknowledged.

```rust
amqp.with_recovery(config, amqp.Recovery {}, { why, delay_ms => note(why, delay_ms) }) { connection => try work(connection) }?
```

`on_retry` hears why the connection was lost or couldn't be opened, and after how many
milliseconds the next attempt starts. Returns what `session` returns with `.Ok`. Fails with errors
that a new connection can't repair, such as a wrong password or a mistake on a channel: see
[`Error.is_recoverable`](error.html#error-is-recoverable).

{% endraw %}
