---
title: Table
description: "amqp.Table in Blood: an ordered list of named values: message headers, or the arguments of a queue."
parent: Reference
nav_order: 6
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Table

<a id="table"></a>

```rust
@derive(Eq, Show)
pub struct Table { priv fields: Vec<Field> }
```

An ordered list of named values: message headers, or the arguments of a queue.

```rust
let arguments = amqp.Table.new().with("x-queue-type", "quorum").with("x-delivery-limit", 5i32)
```

<h2 id="table-new">Table.new</h2>

```rust
pub fn Table.new() -> Table
```

<h2 id="table-from-fields">Table.from_fields</h2>

```rust
pub fn Table.from_fields(move fields: Vec<Field>) -> Table
```

A table with these fields as they are, even if a name is there twice.

<h2 id="table-len">Table.len</h2>

```rust
pub fn Table.len(t: Table) -> u64
```

<h2 id="table-is-empty">Table.is_empty</h2>

```rust
pub fn Table.is_empty(t: Table) -> bool
```

<h2 id="table-fields">Table.fields</h2>

```rust
pub fn Table.fields(t: Table) -> [Field]
```

The fields in order.

<h2 id="table-with">Table.with</h2>

```rust
pub fn Table.with<T: ToValue>(move t: Table, name: view str, value: T) -> Table from {}
```

Sets `name` and returns the table, so calls can be chained.

<h2 id="table-insert">Table.insert</h2>

```rust
pub fn Table.insert<T: ToValue>(mut t: Table, name: view str, value: T)
```

Sets `name`, replacing its value in place or adding it at the end.

<h2 id="table-remove">Table.remove</h2>

```rust
pub fn Table.remove(mut t: Table, name: str) -> Option<Value>
```

Takes `name` out, if it is there.

<h2 id="table-get-view">Table.get_view</h2>

```rust
pub fn Table.get_view(t: Table, name: str) -> Option<view Value> from { t }
```

The value of `name`. If a server sent it twice, this is the first.

<h2 id="table-contains">Table.contains</h2>

```rust
pub fn Table.contains(t: Table, name: str) -> bool
```

<h2 id="decimal">Decimal</h2>

```rust
@derive(Copy, Eq, Show)
pub struct Decimal {
    pub scale: u8,
    pub value: i32,
}
```

`value` divided by ten, `scale` times.

<h2 id="field">Field</h2>

```rust
@derive(Eq, Show)
pub struct Field {
    /// At most 255 bytes.
    pub name: str,
    pub value: Value,
}
```

One named value of a [`Table`](table.html#table).

<h2 id="tovalue">ToValue</h2>

```rust
pub trait ToValue {
    fn to_value(x: Self) -> Value from {};
}
```

Types that can be a [`Value`](value.html#value).

{% endraw %}
