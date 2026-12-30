---
title: Security and limits
description: "What to know before you deploy the amqp package for Blood: plain-text connections, TLS, untrusted messages, and what it doesn't support."
nav_order: 9
---

# Security and limits

{: .warning }
> Not for production yet. Blood is early pre-alpha, and nobody has audited its TLS and cryptography, nor its bindings to AWS-LC.

## Security

- `amqp://` is **plain text**. The login sends the password itself, not a proof of it, so anybody on the way can read it, and all messages. Use `amqps://` for everything but your own machine or a private network. There is no fallback from `amqps://` to plain text.
- With TLS, the server's certificate and host name are always checked. There is no option to skip that.
- Printing a `Config` hides the password. Printing a `Delivery` or `Return` omits the body and headers. The server's text after a refused login is left out, because it could contain the password.
- Other errors carry the server's text, with names of queues and exchanges. Keep it out of public answers.
- RabbitMQ's account `guest` with the password `guest` only works from the same machine. Make an account for each app, with only the permissions it needs.
- Everything from the server is checked and limited: frames by `frame_max`, messages by `max_message_size`, and headers to 32 levels of nesting. The decoder is fuzzed.
- Set a prefetch limit. When 64 MB of messages wait for your code, the connection stops reading until it catches up, unless another call needs an answer.
- Messages come from whoever may publish to the queue. Treat `body`, `headers` and `reply_to` like any other input.

Please report vulnerabilities [privately](https://github.com/infinitytmbots/amqp.blood/security/advisories/new).

## Limits

Because Blood doesn't have what they need yet:

- **TLS 1.2.** Blood's TLS speaks 1.3 only.
- **Client certificates**, and with them the login mechanism `EXTERNAL`.

Not built so far:

- OAuth 2 tokens that are renewed on an open connection, several server addresses, proxies, `basic.recover`, and AMQP 1.0.
- Finding out by itself what was declared before a connection broke. Your function [sets it up again](reconnect.html).

Good to know:

- **Very busy connections with `tls.awslc`.** It never renews the keys of a connection, and with AES-GCM, TLS 1.3 allows [about 24 million records](https://www.rfc-editor.org/rfc/rfc8446.html#section-5.5) per key. Open a new connection before you have sent that many. A record holds up to 16 KiB, so a small message takes one and a message of 1 MiB takes 65. Acknowledgements and heartbeats count, too. `tls.Unaudited` renews its keys by itself.
- Tested with RabbitMQ 4.4.2 and 3.13.7 on one server. Clusters, Windows and other AMQP 0-9-1 servers are unverified.
- Looking up a host name can't be interrupted by a time limit.
- Text that isn't valid UTF-8, such as a routing key of raw bytes, has the bad parts replaced with U+FFFD.
