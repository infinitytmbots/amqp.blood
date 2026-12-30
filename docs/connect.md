---
title: Connect
description: "Connect Blood to RabbitMQ: addresses, TLS, heartbeats, channels, time limits and every supported option."
nav_order: 2
---

# Connect

`Connection.connect` takes an address, connects and logs in.

```text
amqp://localhost
amqp://user:password@rabbit.example.com:5672/shop
amqps://user:password@rabbit.example.com/shop?heartbeat=30
```

The part after the host is the virtual host. Without one it is `/`. Reserved characters must be percent-encoded: `p@ss` becomes `p%40ss`, and a virtual host called `/a` becomes `/%2Fa`.

{: .warning }
> `amqp://` is plain text: anybody on the way can read the password and all messages. Use `amqps://` outside your own machine or private network.

## Channels

One connection is enough for most apps. The work happens on channels, which are cheap. Give each task its own.

```rust
fn publish_all(connection: amqp.Connection, names: Vec<str>) -> Vec<Result<(), amqp.Error>> needs { amqp.Io, std.tasks.Tasks } {
    std.tasks.par_map(names, { name => try publish_one(connection, name) })
}

fn publish_one(connection: amqp.Connection, name: str) needs { amqp.Io } fails { amqp.Error } {
    let channel = connection.create_channel()?
    defer channel.close()
    let _ = channel.publish("", "names", name)?
}
```

## Heartbeats

Client and server tell each other every few seconds that they are still there. This library does that whenever some task waits in one of its calls. No extra task is needed for that.

If your code can be busy for longer than the heartbeat, a minute by default, without calling the library, the server hangs up. Then let another task run the connection:

```rust
fn work_slowly(connection: amqp.Connection) needs { amqp.Io, std.tasks.Tasks } fails { amqp.Error } {
    race {
        connection.run()?,
        work(connection)?,
    }
}
```

`race` ends both as soon as one of them ends. This needs a root with `provide { std.sys.Host, tls.awslc.Sys, tls.awslc.Live, std.tasks.PoolTasks }`.

## When the server is short of memory

RabbitMQ then takes no messages from anybody. `publish` waits until that is over, and fails with `Error.Blocked` when time runs out. `Connection.blocked()` tells the reason, and `Connection.next_event` waits for the news. Consuming goes on.

## Settings in code

Read an address into a `Config`, change it, and connect.

```rust
fn connect_carefully(url: str) -> amqp.Connection needs { amqp.Io } fails { amqp.Error } {
    let config = amqp.Config.from_url(url)?
    config.connection_name = "checkout"
    config.timeout_ms = 5_000
    amqp.Connection.connect_with(config)?
}
```

| Option in the address | Field | Default | |
|---|---|---|---|
| `heartbeat` | `heartbeat` | 60 | seconds, 0 turns it off |
| `connection_timeout` | `connection_timeout_ms` | 30,000 | for connecting, with TLS and login |
| `channel_max` | `channel_max` | 2047 | channels at once |
| `frame_max` | `frame_max` | 131,072 | bytes |
| `cacertfile` | `tls_ca_file` | the system's | PEM file with the authorities to trust |
| | `timeout_ms` | 30,000 | for each call that waits for the server, 0 means none |
| | `max_message_size` | 134,217,728 | bytes, a larger message ends the connection |
| | `connection_name` | | shown in RabbitMQ's logs and management pages |

Unknown options are refused.
