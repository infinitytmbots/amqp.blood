---
title: Errors
description: "Tell a closed RabbitMQ channel from a lost connection in Blood, and find out what to do after each amqp error."
nav_order: 7
---

# Errors

Every call fails with `amqp.Error`. The first question is what is still usable:

| Error | Channel | Connection | |
|---|---|---|---|
| `Argument` | open | open | invalid input or an unavailable confirmation number |
| `Blocked` | open | open | this publish was never sent |
| `Nacked` | open | open | at least one destination refused the publish, others may have accepted it |
| `ConsumerCancelled` | open | open | the server ended a consumer |
| `ChannelClosed` | closed | open | the server refused something, with a `code` and `text` |
| `Timeout` | closed, if a call was unanswered | open | |
| `ConnectionClosed` | closed | closed | the server ended it, with a `code` and `text` |
| `Network`, `Tls`, `Protocol` | closed | closed | it broke, or never opened |
| `Auth`, `Config` | | never opened | |
| `Closed` | closed | | you closed it before |
| `Cancelled` | closed, if a call was unanswered | open | the task was cancelled |

`e.is_connection_lost()` is true for the ones that take the connection with them. After a failure, settled confirmation results remain available on the original channel handle.

```rust
fn describe(e: amqp.Error) -> str {
    match e {
        .ChannelClosed(why) if why.code == 406 => "it exists with other settings",
        .ChannelClosed(why) => "refused: ${why.text}",
        _ if e.is_connection_lost() => "the connection is gone",
        _ => "$e",
    }
}
```

## Common codes

| Code | Name | Usual reason |
|---|---|---|
| 320 | `CONNECTION_FORCED` | the server shuts down, or somebody closed the connection there |
| 403 | `ACCESS_REFUSED` | the account may not do this, or a queue has an exclusive consumer |
| 404 | `NOT_FOUND` | no such queue or exchange |
| 405 | `RESOURCE_LOCKED` | the queue belongs to another connection |
| 406 | `PRECONDITION_FAILED` | other settings, a message acknowledged twice, or an acknowledgement that took too long |
| 530 | `NOT_ALLOWED` | no such virtual host, or no access to it |
| 540, 541 | `NOT_IMPLEMENTED`, `INTERNAL_ERROR` | something this server doesn't have, or no longer has |

## Errors that come late

The server doesn't answer a plain `publish` or `ack`. If one is wrong, for example because the exchange doesn't exist, the server closes the channel, and the next call on it reports that. With confirms, `wait_for_confirms` does.
