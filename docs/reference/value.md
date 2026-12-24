---
title: Value
description: "amqp.Value in Blood: one value in a Table, such as a message header."
parent: Reference
nav_order: 7
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Value

<a id="value"></a>

```rust
@derive(Eq, Show)
pub enum Value {
    Null,
    Bool(bool),
    I8(i8),
    U8(u8),
    I16(i16),
    U16(u16),
    I32(i32),
    U32(u32),
    I64(i64),
    F32(f32),
    F64(f64),
    Decimal(Decimal),
    Str(str),
    /// Bytes, or text from the server that isn't valid UTF-8.
    Bytes(Vec<u8>),
    /// Seconds since 1970.
    Timestamp(u64),
    Array(Vec<Value>),
    Table(Table),
}
```

One value in a [`Table`](table.html#table), such as a message header.

These are the types RabbitMQ knows. Two values are equal when their types and contents match, so
`1` as an `I32` isn't equal to `1` as an `I64`.

<h2 id="value-as-str">Value.as_str</h2>

```rust
pub fn Value.as_str(v: Value) -> Option<str>
```

The text of a `Str`.

<h2 id="value-as-bool">Value.as_bool</h2>

```rust
pub fn Value.as_bool(v: Value) -> Option<bool>
```

<h2 id="value-as-i64">Value.as_i64</h2>

```rust
pub fn Value.as_i64(v: Value) -> Option<i64>
```

Any whole number. RabbitMQ and other clients pick the size themselves, so don't rely on one.

{% endraw %}
