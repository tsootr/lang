# Hashing: `std/hash`

Fast, non-cryptographic hash functions: the `Hasher` that the `Hash` trait writes into, and functions that turn data into a number for sharding, deduplication, caching keys and checksums.

`Hasher` is in the prelude. The functions are imported:

```tsootr
import std/hash;
import std/hash.{xxh3, fnv1a, crc32, crc32c, Seed};
```

No capability is needed, except `Rand` to create a random `Seed`.

```tsootr
// Send each user to the same one of n workers, on every machine and every run.
fn shard(user_id: Int, n: Int) -> Int => Int(xxh3(user_id.to_str().to_bytes()) % UInt64(n));

// Skip uploads whose content was already seen in this batch.
fn dedupe(files: List<Bytes>) -> List<Bytes> {
    mut seen: Set<UInt64> = Set.new();
    files.filter(fn(f) => seen.insert(xxh3(f)))
}

println(shard(42, 8) == shard(42, 8));
println(dedupe([b"cat.jpg bytes", b"dog.jpg bytes", b"cat.jpg bytes"]).len());
println(crc32c("123456789"));
// Output:
// true
// 2
// 3808858755
```

Guide: [09 — Traits and generics](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md) for the `Hash` trait.

**These hashes are not secure.** Anyone can find two inputs with the same hash on purpose. For content that an attacker controls and that must not be forged (signatures, content ids that others trust, passwords), use [crypto](crypto.md#hashing).

| Task | Use |
|---|---|
| a `Map` or `Set` key | nothing: implement or derive `Hash`; the map hashes it for you |
| sharding, partitioning, consistent bucketing | `xxh3` (the same result on every machine and every run) |
| a checksum in a file format or a network protocol | `crc32` or `crc32c`, whichever the format specifies |
| a short id for a cache key | `xxh3` (64 bits) or `xxh3_128` |
| a hash that an attacker must not be able to predict | `xxh3_seeded` with a random `Seed`, or `Hasher.keyed` |
| a hash that must resist forgery | `sha256`, `blake3` ([crypto](crypto.md)) |

## `Hasher` and the `Hash` trait

The `Hash` trait's one method feeds a value into a `Hasher` ([built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#core-traits)). Values that are `==` must feed the same data. A derived `Hash` feeds each field in order; a hand-written one feeds exactly what `eq` compares ([hash.tsr](https://github.com/tsootr/examples/blob/main/traits/hash.tsr)):

```tsootr
struct Email { text: Str }

impl Eq for Email {
    fn eq(self, other: Email) -> Bool => self.text.to_lower() == other.text.to_lower();
}

impl Hash for Email {
    fn hash(self, mut h: Hasher) -> () {
        self.text.to_lower().hash(&h);
    }
}

mut seen: Set<Email> = Set.new();
_ = seen.insert(Email { text: "Ada@Example.com" });
println(seen.insert(Email { text: "ada@example.com" }));   // equal, so already present
// Output: false
```

| Signature | Description |
|---|---|
| `fn write(mut self, b: Bytes) -> ()` | feeds raw bytes |
| `fn write_int(mut self, n: Int) -> ()` | also `write_uint64`, `write_byte`; integers are fed in a fixed byte order, so results are the same on every platform |
| `fn finish(self) -> UInt64` | the hash of everything fed so far |
| `Hasher.new() -> Hasher` | a hasher with the process's random key, the one `Map` and `Set` use |
| `Hasher.keyed(seed: Seed) -> Hasher` | a hasher with your key |
| `Hasher.fixed() -> Hasher` | no key: the same results on every run and every machine |
| `hash.of<T: Hash>(x: T) -> UInt64` | shorthand for `Hasher.fixed()`, `x.hash(&h)`, `h.finish()` |

`Map` and `Set` use SipHash-1-3 with a key chosen at random when the process starts, so the hashes change on every run. Never store them or send them to another process: use `hash.of` or `xxh3` for that.

## Hash functions

| Signature | Description |
|---|---|
| `xxh3(data: Bytes) -> UInt64` | very fast on both short and long inputs |
| `xxh3_128(data: Bytes) -> UInt128` | fewer collisions for large sets of ids |
| `xxh3_seeded(data: Bytes, seed: Seed) -> UInt64` | `xxh3` mixed with a secret seed, so outsiders can't predict or collide the values |
| `fnv1a(data: Bytes) -> UInt64` | small and simple; `fnv1a_32` returns a `UInt32` |
| `crc32(data: Bytes) -> UInt32` | the CRC used by gzip, zip and PNG ([compress](compress.md), [archive](archive.md), [image](image.md)) |
| `crc32c(data: Bytes) -> UInt32` | the CRC used by storage systems and network protocols; uses a dedicated processor instruction where there is one ([crypto/raw](crypto-raw.md#carry-less-multiplication)) |
| `Xxh3.new(seed: Option<Seed> = none) -> Xxh3` | incremental: `fn update(mut self, data: Bytes) -> ()`, `fn finish(self) -> UInt64`; `Crc32` and `Crc32c` have the same shape |
| `Seed.random() -> Seed with Rand` | a new random seed; keep it for as long as the hashes must stay comparable |
| `Seed.from_bytes(b: [Byte; 16]) -> Seed` | for a seed kept in configuration, so several instances agree |

A string literal can be given where `Bytes` is expected; for a `Str` in a variable, write `xxh3(text.to_bytes())`.

The incremental forms give the same result as the one-call forms: `Xxh3` fed `a` then `b` equals `xxh3(a + b)`.

## Testing

`Hasher.fixed()`, `xxh3`, `fnv1a` and the CRCs are pure and the same on every platform, so tests compare their results with literal values. Code that uses `Seed.random()` gets repeatable seeds from `SeededRand` ([testing](testing.md#fakes)).

```tsootr
test "crc32c of a known input" {
    expect_eq(crc32c("123456789"), 0xE306_9283);
}
```

## See also

- [crypto](crypto.md) for hashes that resist forgery (`sha256`, `blake3`) and for MACs.
- [map](map.md) and [set](set.md), which use `Hash`.
- [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#core-traits) for the `Hash` and `Eq` rules.

## Design rationale

- **Fast hashes separate from cryptographic ones.** The two are for different jobs; a separate module makes it visible which one a piece of code relies on.
- **Stable results.** `xxh3`, `fnv1a` and the CRCs give the same value on every machine and every run, so they can be stored and compared across processes. `Map` and `Set` use a randomly keyed hasher instead, which is why their iteration order is defined by insertion, not by hash.
