# Cryptographic building blocks: `std/crypto/raw`

The primitives that [crypto](crypto.md), [tls](tls.md) and cryptography packages are built from: block ciphers, carry-less multiplication, hash compression functions and elliptic-curve field arithmetic. Applications should not use this module: [crypto](crypto.md) offers one safe, complete choice per task, while these functions do one step each and are easy to combine wrongly (reusing a nonce, skipping an authentication check). The `raw-crypto` lint warns when this module is imported outside a library package.

*Planned.* First, only the standard library itself uses these functions. They open to other packages once [crypto](crypto.md) and [tls](tls.md) have shown that their form is right.

```tsootr
import std/crypto/raw.{aes, clmul, sha, field};
```

Guide: [18 — Writing libraries](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#constant-time-code).

## Why this module exists

Some cryptographic algorithms are slow or hard to make safe in ordinary code:

- **AES** looks up tables indexed by secret bytes. Which memory a program reads can be observed through the processor's caches, so table-based AES leaks the key. Processors have instructions that compute an AES round in constant time and much faster.
- **GCM** (used by TLS 1.3's most common cipher suite) and some checksums multiply polynomials over bits, *carry-less multiplication*, which processors offer as one instruction and which takes dozens of ordinary operations otherwise.
- **SHA-1 and SHA-2** have dedicated instructions on recent processors, several times faster than the portable code.

Tsootr code can't issue a specific processor instruction ([simd](simd.md#what-libraries-build-on-it)). This module gives each of these instructions a name. On a processor without the instruction, the compiler uses a portable version written in Tsootr that is **constant-time**, never a table indexed by secret values, so the choice of processor never changes what an attacker can measure, only the speed. The functions are implemented by the compiler ([built-in types](https://github.com/tsootr/reference/blob/main/builtin-types.md#types-the-compiler-implements)), and the portable versions are tested against the instructions with `tsootr test --cpu=all` ([simd](simd.md#testing)).

## Which processor runs the program

A program asks the processor which instructions it has when it first needs to know, and remembers the answer. Each function then uses the instruction or the portable version. The results are the same.

| Instructions | For | On x86-64 processors |
|---|---|---|
| AES-NI | `aes`, AES-GCM | nearly all since 2010 |
| PCLMULQDQ with SSSE3 | AES-GCM | nearly all since 2010 |
| SSE 4.2 | `clmul.crc32c_step` | nearly all since 2008 |
| SHA (later) | `sha` | AMD since 2017, Intel servers since 2021 |

With the environment variable `TSOOTR_CPU=baseline`, a program uses only the portable versions. That is for tests: each of them runs both ways. Code that runs during compilation, or without a system, always uses them.

**The portable versions:** AES calculates four blocks at once with single bits of 64-bit numbers (*bitslicing*), and carry-less multiplication leaves gaps between the bits, so that a carry can't reach the next one. Neither has a table or a branch that depends on a value. They are much slower: in a program built by the compiler in Tsootr, AES-256 takes one second for about 35 MB, and for 4 GB with the instructions.

## AES

| Signature | Description |
|---|---|
| `aes.expand_key_128(key: [Byte; 16]) -> aes.Key128` | the round keys of AES-128; also `expand_key_256` |
| `aes.encrypt_block(k: aes.Key128, block: [Byte; 16]) -> [Byte; 16]` | one block; also for `Key256` |
| `aes.encrypt_blocks8(k: aes.Key128, blocks: [[Byte; 16]; 8]) -> [[Byte; 16]; 8]` | eight independent blocks at once, which the instructions process in parallel: counter mode |
| `aes.decrypt_block(k: aes.Key128, block: [Byte; 16]) -> [Byte; 16]` | the inverse of `encrypt_block`; also for `Key256` |
| `aes.round(state: U8x16, round_key: U8x16) -> U8x16`, `aes.last_round` | a single encryption round, for algorithms built on the AES round (AEGIS) |

Key types are `@secret` ([crypto](crypto.md#constant-time-operations)), so the `secret-branch` lint applies to them.

```tsootr
import std/encoding/hex;

// The test vector of the AES standard (FIPS-197, appendix C.1)
val key: [Byte; 16] = (try hex.decode("000102030405060708090a0b0c0d0e0f")).array(0);
val plain: [Byte; 16] = (try hex.decode("00112233445566778899aabbccddeeff")).array(0);
val k = aes.expand_key_128(key);
val cipher = aes.encrypt_block(k, plain);
println(hex.encode(Bytes.from(cipher.to_list())));
println(aes.decrypt_block(k, cipher) == plain);
// Output:
// 69c4e0d86a7b0430d8cdb78070b4c55a
// true
```

## Carry-less multiplication

| Signature | Description |
|---|---|
| `clmul.mul(a: UInt64, b: UInt64) -> UInt128` | the carry-less product of two 64-bit values |
| `clmul.mul_x2(a: U64x2, b: U64x2) -> (UInt128, UInt128)` | two products at once |
| `clmul.ghash_mul(x: [Byte; 16], h: [Byte; 16]) -> [Byte; 16]` | the multiplication in the field of GCM's authentication, including its reduction |
| `clmul.crc32c_step(crc: UInt32, x: UInt64) -> UInt32` | eight bytes of CRC-32C, with the processor's CRC instruction where there is one |

The CRC functions of [hash](hash.md) use `clmul.mul` to process 64 bytes per step, and `crc32c` uses `crc32c_step`.

## Hash compression functions

| Signature | Description |
|---|---|
| `sha.sha256_compress(mut state: [UInt32; 8], block: [Byte; 64]) -> ()` | one 64-byte block of SHA-256 |
| `sha.sha512_compress(mut state: [UInt64; 8], block: [Byte; 128]) -> ()` | the same for SHA-512: one 128-byte block into the state |
| `sha.sha1_compress(mut state: [UInt32; 5], block: [Byte; 64]) -> ()` | for legacy protocols only; SHA-1 is broken for signatures |

Padding, lengths and the incremental API are in [crypto](crypto.md#hashing), written in Tsootr on top of these.

## Field arithmetic for elliptic curves

Key exchange and signatures in TLS (X25519, P-256, Ed25519) compute with integers of 255 or 256 bits modulo a prime. They are written in ordinary Tsootr with `UInt64` limbs and constant-time selections ([crypto](crypto.md#constant-time-operations)); no special instruction is needed. This module exposes the shared pieces so that packages implementing other curves reuse code that has already been reviewed:

| Signature | Description |
|---|---|
| `field.add_carry(a: UInt64, b: UInt64, carry: UInt64) -> (UInt64, UInt64)` | sum and carry out; also `sub_borrow` |
| `field.mul_add(a: UInt64, b: UInt64, c: UInt64, d: UInt64) -> (UInt64, UInt64)` | `a × b + c + d` as two 64-bit halves, which never overflows |
| `field.P25519`, `field.P256` | the field types of the two curves, with `add`, `sub`, `mul`, `square`, `invert` and `ct_select`, all constant-time |

## What TLS and JSON Web Tokens need

For the library only. Programs sign with [`signature`](crypto.md#signatures), which offers one kind.

| What | Used for |
|---|---|
| P-256: key exchange | TLS with servers that don't know X25519 |
| P-256: signing and checking (ECDSA with SHA-256) | certificates, and JSON Web Tokens with `ES256` |
| P-384: checking (ECDSA with SHA-384) | certificates: some authorities sign with a P-384 key, also when the key of the server is P-256 |
| RSA: checking, with PKCS #1 v1.5 and PSS, and SHA-256, SHA-384 or SHA-512 | certificates, TLS, and the tokens of identity providers (`RS256`) |

**Signing with RSA isn't offered.** A server needs a certificate with a P-256 key, which every common authority offers, or with an Ed25519 key between your own services. Browsers don't accept the second kind.

**What is refused:**

- RSA keys below 2048 bits or above 8192, and exponents that are even, below 3, or longer than 32 bits. Without an upper limit, a key from outside could make a check as slow as its sender likes.
- Signatures with SHA-1.
- Points that aren't on the curve, and numbers outside of their range.
- RSA padding that differs in any byte from what the standard says. For PKCS #1 v1.5, the library makes the whole padding itself and compares, and doesn't read the one in the signature. With PSS, the salt has to be as long as the hash.

**The random number of an ECDSA signature** comes from the secret key and the message (RFC 6979), and not from `Rand`. If one of them is used twice, or a few of its bits are known, others can calculate the secret key.

**Constant time:** the key exchange and signing with P-256 take the same way for every secret, and `tools/constant-time` follows both. Additions of points use formulas without special cases. Checking a signature handles nothing secret, so it may take shortcuts.

**The arithmetic** of both curves and of RSA is the same code, with 4, 6 or up to 128 words of 64 bits (Montgomery multiplication). The product of two words is one instruction ([Z0018](../optimizations/Z0018.md)). In a program built by the compiler in Tsootr, a key exchange, a signature or a check with P-256 takes about 2 ms, a check with P-384 about 5 ms, and one with RSA-2048 about 0.3 ms.

## Testing

Each function has the published test vectors of its standard as tests in the standard library. A package built on this module should also compare its output with the vectors of the protocol it implements, and use a property test against a slow reference version ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#proving-a-library-correct-and-fast)).

## See also

- [crypto](crypto.md), the module applications use.
- [simd](simd.md) for the other portable processor operations.
- [18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#constant-time-code) for constant-time code.

## Design rationale

- **Instructions behind named functions.** The language has no inline assembly ([simd](simd.md#design-rationale)). The few instructions that cryptography can't do without become functions with a defined result on every processor, so code that uses them stays portable and testable on any machine.
- **Constant-time fallbacks only.** A fast but table-based fallback would make security depend on which processor runs the program. Every fallback is slower but leaks nothing; most server processors have the instructions anyway.
- **Kept away from applications.** These are the parts that are dangerous when combined wrongly. Applications use [crypto](crypto.md), where every function is a complete, safe operation.
