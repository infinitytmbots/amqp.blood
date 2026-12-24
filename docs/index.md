---
title: Get started
description: "Install the RabbitMQ client for the Blood programming language, connect to a server, and send and receive your first message."
nav_order: 1
permalink: /
---

# amqp

A RabbitMQ client for the [Blood](https://blood-lang.org) programming language. It speaks AMQP 0-9-1, declares queues and exchanges, publishes with confirms, and consumes.

{: .warning }
> Not for production yet. Blood is early pre-alpha, and its cryptography and TLS, which `amqps://` relies on, are unaudited.
> This version is built and tested with Blood 0.0.21 and RabbitMQ 4.4.2 and 3.13.7.

## Install

Start a server to try things out:

```sh
docker run --rm -p 127.0.0.1:5672:5672 rabbitmq:4
```

Put this in your `package.blood`, then run `blood pkg lock`. The `caps` and `grants` let the client use the network.

```rust
Package {
    name: "app"
    entry: "app.main"
    deps: [
        Dep {
            name: "amqp"
            source: .Git { url: "https://github.com/infinitytmbots/amqp.blood", tag: "v0.1.0" }
            caps: [.Clock, .Fs, .Net, .Random]
        }
    ]
    grants: [
        Grant { via: ["amqp", "tls"], caps: [.Fs] }
        Grant { via: ["amqp", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

## First program

```rust
namespace app

pub fn main() fails { std.sys.IoError, amqp.Error } {
    provide { std.sys.Host } {
        let connection = amqp.Connection.connect("amqp://localhost")?
        defer connection.close()
        let channel = connection.create_channel()?
        defer channel.close()

        channel.queue_declare("hello")?
        channel.publish("", "hello", "Hello, Blood!")?

        let consumer = channel.consume("hello")?
        if consumer.next()? is .Some(message) {
            std.sys.Stdio.write_out("${std.text.from_utf8_lossy(message.body)}\n")?
            channel.ack(message)?
        }
    }
}
```

It prints `Hello, Blood!`.

## Three things to know

- Functions that use the client declare `needs { amqp.Io }`.
- Connections and channels must be closed. Forgetting is a compile error, and `defer x.close()` takes care of it.
- A mistake, such as a queue that doesn't exist, closes its channel. The connection and its other channels go on.

## Where next

- [Connect](connect.html): addresses, TLS, heartbeats and settings
- [Queues and exchanges](queues-and-exchanges.html)
- [Publish](publish.html): properties, confirms and returned messages
- [Consume](consume.html): acknowledgements and prefetch
- [Reconnect](reconnect.html): carry on after a failure
- [Errors](errors.html)
- [Testing](testing.html): test your app without a server
- [Security and limits](security-and-limits.html): read this before you deploy
- [Reference](reference/): every public function and type
