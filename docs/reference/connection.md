---
title: Connection
description: "amqp.Connection in Blood: a connection to a RabbitMQ server."
parent: Reference
nav_order: 2
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Connection

<a id="connection"></a>

```rust
pub struct Connection { priv core: std.sync.Shared<Core> }
```

A connection to a RabbitMQ server.

One connection serves many [`Channel`](channel.html#channel)s, and many tasks. It works without a task of its own: the
calls that wait for the server also keep the connection going. If your code can be busy for longer
than the heartbeat without making any call, let another task [`Connection.run`](connection.html#connection-run) it.

```rust
let connection = amqp.Connection.connect("amqp://localhost")?
defer connection.close()
```

<h2 id="connection-connect">Connection.connect</h2>

```rust
pub fn Connection.connect(url: str) -> Connection needs { Io } fails { Error }
```

Connects to an address such as `amqp://user:password@host/vhost`. See [`Config.from_url`](other-types.html#config-from-url).

<h2 id="connection-connect-with">Connection.connect_with</h2>

```rust
pub fn Connection.connect_with(config: Config) -> Connection needs { Io } fails { Error }
```

Connects and logs in.

<h2 id="connection-create-channel">Connection.create_channel</h2>

```rust
pub fn Connection.create_channel(c: Connection) -> Channel needs { Io } fails { Error }
```

Opens a channel. Most of AMQP happens on channels. They are cheap, so use one for each task.

<h2 id="connection-create-confirm-channel">Connection.create_confirm_channel</h2>

```rust
pub fn Connection.create_confirm_channel(c: Connection) -> Channel needs { Io } fails { Error }
```

Opens a channel with publisher confirms already enabled. Each [`Channel.publish`](channel.html#channel-publish) on
it returns a number that can be passed to [`Channel.wait_for_confirm`](channel.html#channel-wait-for-confirm).

<h2 id="connection-is-open">Connection.is_open</h2>

```rust
pub fn Connection.is_open(c: Connection) -> bool
```

True until the connection is closed or lost.

<h2 id="connection-blocked">Connection.blocked</h2>

```rust
pub fn Connection.blocked(c: Connection) -> Option<str>
```

Why the server takes no messages for now, or `.None` if it does. Consuming goes on meanwhile.

<h2 id="connection-next-event">Connection.next_event</h2>

```rust
pub fn Connection.next_event(c: Connection, wait_ms: u64) -> Option<ConnectionEvent> needs { Io } fails { Error }
```

Waits for news about the connection, up to `wait_ms`. `.None` means there was none.

It keeps the latest 16. Fails when the connection has ended.

<h2 id="connection-run">Connection.run</h2>

```rust
pub fn Connection.run(c: Connection) needs { Io } fails { Error }
```

Keeps the connection going until it ends, so that other tasks can take their time between calls.

```rust
race {
    connection.run()?,
    handle_messages(channel)?,
}
```

Returns when the connection is closed from this side or the task is cancelled, and fails when the
connection is lost.

<h2 id="connection-close">Connection.close</h2>

```rust
pub fn Connection.close(move c: Connection) needs { Io }
```

Closes the connection and all its channels. The server puts messages that weren't acknowledged
back into their queues.

<h2 id="connectionevent">ConnectionEvent</h2>

```rust
@derive(Eq, Show)
pub enum ConnectionEvent {
    /// The server is short of memory or disk space, and takes no messages until `Unblocked`.
    Blocked { reason: str },
    Unblocked,
}
```

News about a whole [`Connection`](connection.html#connection).

{% endraw %}
