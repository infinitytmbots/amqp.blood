# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, a minor version may contain breaking changes.

## 0.2.1

- Updated to Blood 0.0.30 and its TLS packages.

## 0.2.0

For Blood 0.0.28. Apps now choose who does TLS, because Blood 0.0.27 leaves that to them. This breaks code written for 0.1.2.

- **`amqp.Io` includes `tls.Tls`.** Add TLS layers where you provide `std.sys.Host`:

  ```rust
  provide { std.sys.Host, tls.awslc.Sys, tls.awslc.Live } { .. }
  ```

- In `package.blood`, set `toolchain: "0.0.28"`, add the dependencies `tls` and `tls.awslc`, remove the grant for `["amqp", "tls"]`, and give the other grant a `source`. [Get started](README.md#get-started) has all of it.
- `amqps://` now also works with [AWS-LC](https://github.com/aws/aws-lc), through Blood's `tls.awslc`. Blood's own TLS is `tls.Unaudited`.
- With `tls.Disabled`, `amqps://` never logs in. Once the server is reached, it fails with an `Error.Tls` that says why.

## 0.1.2

- Updated to Blood 0.0.25 and its TLS packages.
- Login no longer copies the username and password into separate byte arrays. Reading numeric URL options also avoids a temporary copy.

## 0.1.1

- For Blood 0.0.23.
- Fixed a stall over `amqps://`: when much arrived at once, the last messages could wait until the server sent something else. Nothing was lost.

## 0.1.0

First release, for Blood 0.0.21.

- Added `Connection.create_confirm_channel()` and synchronized confirm numbering with the order of frames on the channel.
- Confirm waits reject invalid numbers and disabled confirms. Individual lookups preserve previously reported refusals within a bounded history.
- Consumer handles stay attached to their own deliveries when tags are reused.
- Delivery and return logs omit bodies and headers. The retry guide covers partial routing and deduplication.
