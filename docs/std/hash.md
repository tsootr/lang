# Hashing: `std/hash`

Fast, non-cryptographic hash functions: the `Hasher` that the `Hash` trait writes into, and functions that turn data into a number for sharding, deduplication, caching keys and checksums.

`Hasher` is in the prelude. The functions are imported:

```tsootr
import std/hash;
import std/hash.{xxh3, crc32, crc32c, siphash, Seed};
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

**These hashes are not secure.** Anyone can find two inputs with the same hash on purpose; only `siphash` and a keyed `Hasher` prevent that, as long as nobody else knows the seed. For content that an attacker controls and that must not be forged (signatures, content ids that others trust, passwords), use [crypto](crypto.md#hashing).

| Task | Use |
|---|---|
| a `Map` or `Set` key | nothing: implement or derive `Hash`; the map hashes it for you |
| sharding, partitioning, consistent bucketing | `xxh3` (the same result on every machine and every run) |
| a checksum in a file format or a network protocol | `crc32` or `crc32c`, whichever the format specifies |
| a short id for a cache key | `xxh3` (64 bits) or `xxh3_128` |
| a hash that an attacker must not be able to predict | `siphash` with a random `Seed`, or `Hasher.keyed` |
| a hash that must resist forgery | `sha256`, `blake3` ([crypto](crypto.md)) |

## `Hasher` and the `Hash` trait

The `Hash` trait's one method feeds a value into a `Hasher` ([built-in types](../reference/L0104.md)). Values that are `==` must feed the same data. A derived `Hash` feeds each field in order; a hand-written one feeds exactly what `eq` compares ([hash.tsr](https://github.com/tsootr/examples/blob/main/traits/hash.tsr)):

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
| `fn write(mut self, b: Bytes) -> ()` | feeds the bytes and their number, so that `ab` and `c` differ from `a` and `bc` |
| `fn write_int(mut self, n: Int) -> ()` | also `write_uint64`, `write_byte`; integers are fed in a fixed byte order, so results are the same on every platform |
| `fn finish(self) -> UInt64` | the hash of everything fed so far |
| `Hasher.keyed(seed: Seed) -> Hasher` | a hasher with your key |
| `Hasher.fixed() -> Hasher` | no key: the same results on every run and every machine, also during compilation |
| `hash.of<T: Hash>(x: T) -> UInt64` | shorthand for `Hasher.fixed()`, `x.hash(&h)`, `h.finish()` |

A `Hasher` computes SipHash-1-3.

**`Map` and `Set` use a key that is chosen at random when the process starts.** Without one, a client that chooses the keys, such as the fields of a form or of a JSON object, could send thousands that all land in the same place, and each lookup would search through all of them. The key is never visible: a map keeps the order of insertion, and no function returns the hashes that it uses. A [program without a system](../rules/R2601.md) has no source of random numbers and uses a fixed key. So does a map that was made during compilation, until something is inserted into a copy of it.

## Hash functions

| Signature | Description |
|---|---|
| `xxh3(data: Bytes) -> UInt64` | very fast on both short and long inputs; the same values as the function `XXH3_64bits` of xxHash |
| `xxh3_128(data: Bytes) -> UInt128` | fewer collisions for large sets of ids; the same values as `XXH3_128bits` |
| `siphash(data: Bytes, seed: Seed) -> UInt64` | SipHash-2-4: without the seed, nobody can predict a value or find two inputs with the same one. Slower than `xxh3` |
| `fnv1a(data: Bytes) -> UInt64` | small and simple; `fnv1a_32` returns a `UInt32` |
| `crc32(data: Bytes) -> UInt32` | the CRC used by gzip, zip and PNG ([compress](compress.md), [archive](archive.md), [image](image.md)) |
| `crc32c(data: Bytes) -> UInt32` | the CRC used by storage systems and network protocols; *planned:* a dedicated processor instruction where there is one ([crypto/raw](crypto-raw.md#carry-less-multiplication)) |
| `Xxh3.new() -> Xxh3` | incremental: `fn update(mut self, data: Bytes) -> ()`, `fn finish(self) -> UInt64`; `Crc32` and `Crc32c` have the same shape, with a `UInt32` |
| `Seed.random() -> Seed with Rand` | a new random seed; keep it for as long as the hashes must stay comparable |
| `Seed.from_bytes(b: [Byte; 16]) -> Seed` | for a seed kept in configuration, so several instances agree. A seed is shown as `***` |

A string literal can be given where `Bytes` is expected; for a `Str` in a variable, write `xxh3(text.to_bytes())`.

The incremental forms give the same result as the one-call forms: `Xxh3` fed `a` then `b` equals `xxh3(a + b)`.

## Testing

`Hasher.fixed()`, `hash.of`, `xxh3`, `fnv1a` and the CRCs are pure and the same on every platform, so tests compare their results with literal values. Code that uses `Seed.random()` gets repeatable seeds from `SeededRand` ([testing](testing.md#fakes)).

```tsootr
test "crc32c of a known input" {
    expect_eq(crc32c("123456789"), 0xE306_9283);
}
```

## See also

- [crypto](crypto.md) for hashes that resist forgery (`sha256`, `blake3`) and for MACs.
- [map](map.md) and [set](set.md), which use `Hash`.
- [built-in types](../reference/L0104.md) for the `Hash` and `Eq` rules.

## Design rationale

- **Fast hashes separate from cryptographic ones.** The two are for different jobs; a separate module makes it visible which one a piece of code relies on.
- **Stable results.** `xxh3`, `fnv1a` and the CRCs give the same value on every machine and every run, so they can be stored and compared across processes. `Map` and `Set` use a randomly keyed hasher instead, which is why their iteration order is defined by insertion, not by hash.
- **A safe hash for every map.** SipHash costs a few dozen nanoseconds per lookup more than the fastest hashes without a key. A faster hash for some maps would leave it to each programmer to know which keys come from outside.
- **No hasher with the key of the process.** Its values would differ from run to run in a function that has no capability for that. `Hasher.keyed` takes a `Seed`, and a random one needs `Rand`.
- **No `xxh3` with a seed.** xxHash doesn't promise that a secret seed protects against collisions made on purpose. SipHash was designed for that.
