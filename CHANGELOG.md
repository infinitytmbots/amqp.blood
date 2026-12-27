# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, a minor version may contain breaking changes.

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
