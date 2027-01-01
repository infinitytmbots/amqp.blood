<div align="center">

# amqp

**A RabbitMQ client for Blood.**

[Documentation](https://amqp.bloodpkgs.org/) · [Get started](#get-started) · [Examples](#examples) · [Reference](#reference) · [Security](#security) · [Limits](#limits) · [Changelog](CHANGELOG.md)

</div>

> [!WARNING]
> **Not for production yet.** Blood is early pre-alpha, and nobody has audited its TLS and cryptography, nor its bindings to AWS-LC.
> This version is built and tested with Blood 0.0.30 and RabbitMQ 4.4.2 and 3.13.7.

amqp is a library for the [Blood](https://github.com/anomalyco/blood) programming language. It speaks AMQP 0-9-1 with RabbitMQ's extensions: it declares queues and exchanges, publishes and consumes.

- **Publisher confirms.** `unconfirmed()` lists unanswered publishes. Refused and unanswered messages may have reached a queue. Deduplicate retries and check mandatory returns for unroutable messages.
- **Recovers.** [`with_recovery`](#carry-on-after-a-failure) connects again and sets everything up again.
- **Clear errors.** A mistake closes its channel, a failure the connection, and the error tells which.
- **Easy to test.** [`amqp.Fake`](#test-without-a-server) is a small broker in memory, so your app's tests need no RabbitMQ.
- **Shares well.** Many tasks can use one connection, and even one channel. No background task is needed.
- **Hard to leak.** Forgetting to close a connection or channel is a compile error.

## Get started

You need a RabbitMQ server. This starts one for trying things out:

```sh
docker run --rm -p 127.0.0.1:5672:5672 rabbitmq:4
```

A client needs the network, so Blood asks you to allow that. Put this in your `package.blood`, then run `blood pkg lock`:

```rust
Package {
    name: "app"
    entry: "app.main"
    toolchain: "0.0.30"
    deps: [
        Dep {
            name: "amqp"
            source: .Git { url: "https://github.com/infinitytmbots/amqp.blood", tag: "v0.2.0" }
            caps: [.Clock, .Fs, .Net, .Random]
        }
        Dep { name: "tls", source: .Blood, caps: [.Fs] }
        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] }
    ]
    grants: [Grant { source: .Blood, via: ["amqp", "tls.io"], caps: [.Fs, .Net] }]
}
```

```rust
namespace app

pub fn main() fails { std.sys.IoError, amqp.Error } {
    provide { std.sys.Host, tls.awslc.Sys, tls.awslc.Live } {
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

This prints `Hello, Blood!`.

### Choose a TLS layer

Your app chooses who does TLS, even if it only uses `amqp://`. The program above uses AWS-LC:

| Layers to provide | |
|---|---|
| `tls.awslc.Sys, tls.awslc.Live` | [AWS-LC](https://github.com/aws/aws-lc), Amazon's TLS library in C. Doesn't build for musl or Windows on ARM. |
| `tls.Unaudited` | Blood's own TLS. Leave out the dependency `tls.awslc`. |
| `tls.Disabled` | Refuses `amqps://`. For tests, and apps that only use plain text. |

## Examples

Functions that use the client declare `needs { amqp.Io }`.

### Work through a queue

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

Messages without an answer are delivered again when the channel closes. If the server cancels the consumer, `next` fails, so your app can't stop working without a word. `channel.next_event` serves all consumers of a channel from one task.

### Know that a message arrived

```rust
fn place_order(channel: amqp.Channel, order: str) needs { amqp.Io } fails { amqp.Error } {
    channel.confirm_select()?
    channel.publish("shop", "order.placed", order, amqp.Properties { delivery_mode: .Some(.Persistent) })?
    channel.wait_for_confirms()?
}
```

For speed, publish many messages before you wait.

### Set up queues and exchanges

```rust
fn set_up(channel: amqp.Channel) needs { amqp.Io } fails { amqp.Error } {
    channel.exchange_declare("shop", "topic")?
    channel.exchange_declare("shop.failed", "fanout")?
    let arguments = amqp.Table.new().with("x-queue-type", "quorum").with("x-dead-letter-exchange", "shop.failed")
    channel.queue_declare("orders", amqp.QueueDeclareOptions { arguments })?
    channel.queue_bind("orders", "shop", "order.*")?
}
```

### Ask and answer

```rust
fn ask(channel: amqp.Channel, question: str) -> str needs { amqp.Io } fails { amqp.Error } {
    let inbox = channel.queue_declare("", amqp.QueueDeclareOptions { exclusive: true, durable: false })?.name
    let replies = channel.consume(inbox, amqp.ConsumeOptions { no_ack: true })?
    channel.publish("", "questions", question, amqp.Properties { reply_to: .Some(inbox), correlation_id: .Some("1") })?
    while replies.next()? is .Some(reply) {
        if reply.properties.correlation_id == .Some("1") { return std.text.from_utf8_lossy(reply.body) }
    }
    ""
}
```

### Carry on after a failure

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

`work` runs again from the start with each new connection. Messages that weren't acknowledged come again, so handling one twice must do no harm.

### Take your time

The connection stays alive while some task waits in a call to it. If your code can be busy for longer than the heartbeat, a minute by default, let another task run the connection:

```rust
fn work_slowly(connection: amqp.Connection) needs { amqp.Io, std.tasks.Tasks } fails { amqp.Error } {
    race {
        connection.run()?,
        work(connection)?,
    }
}
```

### Tell errors apart

```rust
fn has_queue(connection: amqp.Connection, name: str) -> bool needs { amqp.Io } fails { amqp.Error } {
    let channel = connection.create_channel()?
    defer channel.close()
    match (try channel.queue_declare_passive(name)) {
        .Ok(_) => true,
        .Err(.ChannelClosed(why)) if why.code == 404 => false,
        .Err(e) => fail e.clone(),
    }
}
```

After `Error.ChannelClosed`, open a new channel. `e.is_connection_lost()` tells when the whole connection is gone.

### Test without a server

```rust
test "an order reaches its queue" {
    provide { std.sys.Host, tls.Disabled } {
        let fake = amqp.Fake.new()
        defer fake.close()
        let connection = fake.connect()?
        defer connection.close()
        let channel = connection.create_channel()?
        defer channel.close()
        set_up(channel)?
        place_order(channel, "three apples")?
        assert fake.ready("orders") == .Some(1)
        // Anything can go wrong on a real network.
        fake.disconnect()
        assert (try place_order(channel, "a pear")) is .Err(e) && e.is_connection_lost()
    }
}
```

The fake routes, redelivers and dead-letters like RabbitMQ: this package runs the same tests on both. [Testing](https://amqp.bloodpkgs.org/testing.html) lists what it leaves out.

## Reference

| `Connection` | |
|---|---|
| `connect`, `connect_with`, `close` | |
| `create_channel`, `create_confirm_channel` | open a channel with optional publisher confirms |
| `run` | keep it alive while other tasks are busy |
| `is_open`, `blocked`, `next_event` | is it usable, and does the server take messages |

| `Channel` | |
|---|---|
| `queue_declare`, `queue_declare_passive`, `queue_bind`, `queue_unbind`, `queue_purge`, `queue_delete` | |
| `exchange_declare`, `exchange_declare_passive`, `exchange_bind`, `exchange_unbind`, `exchange_delete` | |
| `publish`, `take_returns` | send, and get back what no queue wanted |
| `confirm_select`, `wait_for_confirms`, `wait_for_confirm`, `unconfirmed` | track broker replies to publishes |
| `qos`, `consume`, `cancel`, `next_event`, `get` | receive |
| `ack`, `nack`, `reject` | answer |
| `tx_select`, `tx_commit`, `tx_rollback` | transactions |
| `is_open`, `close` | |

`Consumer` has `next`, `next_timeout`, `tag` and `is_cancelled`. The [reference](https://amqp.bloodpkgs.org/reference/) has every type and field.

### Connection settings

| Option in the address | Default | |
|---|---|---|
| `heartbeat` | 60 | seconds, 0 turns it off |
| `connection_timeout` | 30,000 | milliseconds, with TLS and login |
| `channel_max`, `frame_max` | 2047, 131,072 | channels at once, and bytes in a frame |
| `cacertfile` | the system's | PEM file with the authorities to trust, for `amqps://` |

To set more in code, such as `timeout_ms` or `connection_name`, change the fields of `amqp.Config.from_url(url)?` and pass it to `amqp.Connection.connect_with`.

## Security

- `amqp://` is **plain text**. The login sends the password itself, so anybody on the way can read it, and all messages. Use `amqps://` for everything but your own machine or a private network.
- With TLS, the server's certificate and host name are always checked. There is no option to skip that, and no fallback to plain text.
- Printing a `Config` hides the password. Printing a `Delivery` or `Return` omits the body and headers. Other errors carry the server's text, with names of queues and exchanges.
- Everything from the server is checked and limited: frames, message sizes, and the nesting of headers. The decoder is fuzzed.
- Set a prefetch limit with `qos`. Without one, the server sends the whole queue.

Please report vulnerabilities [privately](https://github.com/infinitytmbots/amqp.blood/security/advisories/new).

## Limits

Because Blood doesn't have what they need yet:

- **TLS 1.2.** Blood's TLS speaks 1.3 only.
- **Client certificates**, and with them the login mechanism `EXTERNAL`.

Not built so far:

- Renewing OAuth 2 tokens on an open connection, several server addresses, proxies, `basic.recover`, and AMQP 1.0.
- Remembering what was declared before a connection broke. Your function sets it up again.

Good to know:

- RabbitMQ 4.3 and later treat `qos(count, true)`, the limit for a whole channel, as one for each consumer, and don't report it. `deprecated_features.permit.global_qos = true` in the server's configuration brings it back, but not for quorum queues. [More changes in RabbitMQ 4](https://amqp.bloodpkgs.org/queues-and-exchanges.html#what-rabbitmq-4-changed).
- Tested on one server. Clusters, Windows and other AMQP 0-9-1 servers are unverified.
- Looking up a host name can't be interrupted by a time limit.

## Speed

Processor time that each client needs for a message of 200 bytes, in microseconds. Lower is better.

| | amqp.blood | amqplib 2.4.4 | amqp091-go 1.17.0 | lapin 4.13.0 |
|---|---|---|---|---|
| Publish | 3.0 | 4.0 | 8.7 | 45.6 |
| Publish, wait for confirms every 1000 messages | 5.7 | 5.1 | 19.7 | 49.0 |
| Publish, wait for each confirm | 26.6 | 88.5 | 53.6 | 47.5 |
| Publish with confirms, then consume and acknowledge | 11.5 | 16.1 | 47.5 | 158.3 |

In messages per second, the server was the limit. This library was about level with `amqplib` and `amqp091-go`, except that `amqplib` was faster at publishing without confirms: 111,000 against 75,000. It collects small messages, while this library sends each one at once.

Medians of five rounds with default settings, on an Apple M4 Pro with Blood 0.0.20, Node 24.22, Go 1.26, Rust 1.97 and RabbitMQ 4.4.2 in Docker. The computer was busy with other work, so messages per second varied a lot. The processor time was similar in two runs. `bash bench/run.sh amqp://127.0.0.1:5672` repeats it.

## Testing

Run `blood pkg lock` once, then `blood check`, `blood lint *.blood internal/*.blood` and `blood test`. Most tests run on the fake. With Docker and OpenSSL, these run them on a real server, on 127.0.0.1:35691:

```sh
bash .github/scripts/integration.sh plain
bash .github/scripts/integration.sh alarm
bash .github/scripts/integration.sh tls
bash .github/scripts/integration.sh restart
```

They cut connections with messages unacknowledged and unconfirmed, let the server go silent, raise a memory alarm, check certificates, and kill the server in the middle of work.

## Coming from amqplib

| [`amqplib`](https://amqp-node.github.io/amqplib/) | This library |
|---|---|
| `connect(url)` | `amqp.Connection.connect(url)?` |
| `connection.createChannel()` | `connection.create_channel()?` |
| `createConfirmChannel()` | `connection.create_confirm_channel()?` |
| `assertQueue(q, { arguments })`, `checkQueue(q)` | `queue_declare(q, amqp.QueueDeclareOptions { arguments })?`, `queue_declare_passive(q)?` |
| `assertExchange(e, "topic")`, `bindQueue(q, e, key)` | `exchange_declare(e, "topic")?`, `queue_bind(q, e, key)?` |
| `sendToQueue(q, body)` | `publish("", q, body)?` |
| `prefetch(10)` | `qos(10)?` |
| `consume(q, (message) => ..)` | `let consumer = channel.consume(q)?`, then `consumer.next()?` |
| `ack(message)`, `nack(message, false, false)` | `ack(message)?`, `reject(message, false)?` |
| the `recovery` option with `setup` | `amqp.with_recovery` |

In `lapin` and `pika`, most names are the same with `basic_` in front of `publish`, `consume`, `ack` and the like.

## Issues and license

Bug reports and ideas are welcome in [issues](https://github.com/infinitytmbots/amqp.blood/issues). This is an independent project, not made by the Blood team or RabbitMQ.

amqp is [MIT licensed](LICENSE), and operates solely on a non-profit basis. The license lets you use it for anything, also commercially.
