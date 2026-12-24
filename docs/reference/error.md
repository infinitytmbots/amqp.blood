---
title: Error
description: "amqp.Error in Blood: every failure in this package."
parent: Reference
nav_order: 4
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Error

<a id="error"></a>

```rust
@derive(Eq)
pub enum Error {
    /// The address or a setting is wrong. The text never quotes the address.
    Config(str),
    /// An argument the server would refuse or misread. Nothing was sent.
    Argument(str),
    /// The connection couldn't be opened, or broke.
    Network { address: str, reason: str },
    /// TLS refused the server, or the server refused TLS.
    Tls { address: str, reason: str },
    /// The server refused the login.
    Auth(str),
    /// The server sent something that isn't valid AMQP. The connection was closed.
    Protocol(str),
    /// The server closed the connection.
    ConnectionClosed(CloseReason),
    /// The server closed the channel, usually because of an earlier call on it. Open a new one.
    ChannelClosed(CloseReason),
    /// The server cancelled this consumer, by its tag: its queue was deleted or moved, or a message
    /// waited too long for an acknowledgement. The channel goes on.
    ConsumerCancelled(str),
    /// Time ran out. A channel whose call was still unanswered is closed.
    Timeout { doing: str },
    /// The server takes no messages for now, and didn't change its mind in time. This one wasn't sent.
    Blocked { reason: str },
    /// The server refused these publish numbers. Some queues may already have accepted them.
    Nacked(Vec<u64>),
    /// The channel, or the whole connection, was already closed on this side.
    Closed(str),
    /// The task was cancelled while it waited.
    Cancelled,
}
```

Every failure in this package.

After a failure of one channel, such as `Error.ChannelClosed`, the connection and its other
channels go on. [`Error.is_connection_lost`](error.html#error-is-connection-lost) tells when the whole connection is gone.

<h2 id="error-is-connection-lost">Error.is_connection_lost</h2>

```rust
pub fn Error.is_connection_lost(e: Error) -> bool
```

True if the connection is gone, and with it all its channels.

<h2 id="error-code">Error.code</h2>

```rust
pub fn Error.code(e: Error) -> Option<u16>
```

The server's reply code, if it closed the channel or the connection.

<h2 id="error-is-recoverable">Error.is_recoverable</h2>

```rust
pub fn Error.is_recoverable(e: Error) -> bool
```

True if starting over with a new connection may help: this one was lost, couldn't be opened or
didn't answer in time, or the server cancelled a consumer.

<h2 id="closereason">CloseReason</h2>

```rust
@derive(Eq, Show)
pub struct CloseReason {
    /// AMQP's reply code, such as 404 if a queue doesn't exist, or 406 if it exists with other settings.
    pub code: u16,
    /// The server's explanation. It can contain names of queues and exchanges.
    pub text: str,
    /// The call that caused it, such as 50 and 10 for `queue_declare`. 0 if none did.
    pub class_id: u16 = 0,
    pub method_id: u16 = 0,
}
```

Why the server closed a channel or a connection.

{% endraw %}
