---
title: Other types
description: "Reference for amqp in Blood: Config.from_url, Config.validate, Config."
parent: Reference
nav_order: 8
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Other types

<h2 id="config-from-url">Config.from_url</h2>

```rust
pub fn Config.from_url(url: str) -> Config from {} fails { Error }
```

Reads `amqp://user:password@host:port/vhost?option=value`, or `amqps://` for TLS.

Every part after `//` is optional. Reserved characters must be percent-encoded, so the virtual
host `/` is `%2F`. The options are RabbitMQ's: `heartbeat`, `connection_timeout`, `channel_max` and
`cacertfile`, and also `frame_max`. Unknown ones are refused.

<h2 id="config-validate">Config.validate</h2>

```rust
pub fn Config.validate(c: Config) fails { Error }
```

Checks the settings. [`Connection.connect_with`](connection.html#connection-connect-with) does this for you.

<h2 id="config">Config</h2>

```rust
@derive(Eq)
pub struct Config {
    /// A host name, or an IPv4 or IPv6 address without brackets.
    pub host: str = "localhost",
    pub port: u16 = 5672,
    pub username: str = "guest",
    pub password: str = "guest",
    /// The virtual host.
    pub vhost: str = "/",
    /// Encrypt the connection. Without it, the password and all messages travel as plain text.
    pub tls: bool = false,
    /// PEM file with the certificate authorities to trust instead of the system's.
    pub tls_ca_file: str = "",
    /// Seconds between signs of life. A server that is silent for twice as long counts as gone. The
    /// server may ask for less. 0 turns this off.
    pub heartbeat: u16 = 60,
    /// The largest frame to send and accept, in bytes, from 8192. The server may ask for less. Longer
    /// messages take several frames.
    pub frame_max: u32 = 131_072,
    /// How many channels may be open at once. The server may ask for less.
    pub channel_max: u16 = 2047,
    /// Limit for connecting, with TLS and login.
    pub connection_timeout_ms: u64 = 30_000,
    /// Limit for each call that waits for the server. 0 means none.
    pub timeout_ms: u64 = 30_000,
    /// The largest message to accept, in bytes. A larger one ends the connection.
    pub max_message_size: u64 = 134_217_728,
    /// Shown in RabbitMQ's list of connections and in its logs.
    pub connection_name: str = "",
}
```

Everything a [`Connection`](connection.html#connection) can be told. Every field has a default.

{% endraw %}
