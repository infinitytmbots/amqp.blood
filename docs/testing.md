---
title: Testing
description: "Test Blood code that uses RabbitMQ without a server: amqp.Fake is a small broker in memory that routes, redelivers and breaks on demand."
nav_order: 8
---

# Test your app without a server

`amqp.Fake` is a small broker in memory. Your code gets real connections to it, so channels, consumers, confirms and errors run the same code as in production.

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

Queues, bindings, acknowledgements, prefetch limits, dead-lettering, mandatory messages and the server's usual errors work. This package runs the same tests on the fake and on RabbitMQ.

| | |
|---|---|
| `connect()` | a new connection, all of them see the same queues |
| `ready(queue)`, `unacked(queue)` | how many messages wait, and how many are delivered but not acknowledged |
| `disconnect()` | breaks all connections, and keeps the queues |
| `block(reason)`, `unblock()` | takes no messages, like a server that is short of memory |
| `nack_next(count)` | refuses the next messages on channels with confirms |

{: .warning }
> It refuses `headers` exchanges and transactions. It ignores logins, priorities, lengths and everything about time, so nothing expires. Keep a few tests against a real server for those.
