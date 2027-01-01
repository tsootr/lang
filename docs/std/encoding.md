# Bytes as text: `std/encoding`

Writing bytes as text and reading them back, for places that only take text: JSON, addresses, headers, configuration files, or paper. Each encoding is a module of its own, and none needs a capability.

```tsootr
import std/encoding.{DecodeError};
import std/encoding/base64;
import std/encoding/hex;
import std/encoding/base32;
import std/encoding/base58;
import std/encoding/base85;
import std/encoding/pem;
import std/encoding/pem.{Pem};
```

```tsootr
println(hex.encode(b"Hi!"));
println(base64.encode(b"Hi!"));
println(base32.encode(b"Hi!"));
println(base58.encode(b"Hello"));
println(base85.encode(b"Hello"));
println(try base64.decode("SGkh") == b"Hi!");
// Output:
// 486921
// SGkh
// JBUSC===
// 9Ajdvzr
// NM&qnZv
// true
```

**An encoding hides nothing.** Everyone can read the text back. To keep data secret, encrypt it ([crypto](crypto.md)).

## Which one?

| Encoding | 100 bytes become | Use it for |
|---|---|---|
| [`base64`](#base64) | 136 characters | the usual choice: JSON, headers, email |
| `base64`, for addresses | 134 | tokens, and everything in a URL or a file name |
| [`hex`](#hex) | 200 | hashes and keys that people compare; easy to read byte by byte |
| [`base32`](#base32) | 160 | codes that people type: upper and lower case don't matter |
| [`base58`](#base58) | about 137 | short identifiers that people copy: no characters that look alike |
| [`base85`](#base85) | 125 | the shortest text, where quotes and other special characters do no harm |
| [`pem`](#pem) | about 140, and two lines | keys and certificates in files |

Addresses and their `%20` are in [net/url](url.md), and tables in [data/csv](csv.md).

## Reading is strict

Every `decode` accepts exactly what the matching `encode` can write, except where its table says otherwise. Spaces, line breaks and characters of another alphabet are errors, and so are bits at the end that don't belong to a byte. So two different texts never mean the same bytes, which matters when a text is signed or serves as a key.

To read a text that someone has broken into lines, take the white space out first: `base64.decode(text.split_whitespace().collect().join(""))`.

## `base64`

| Signature | Description |
|---|---|
| `base64.encode(b: Bytes) -> Str` | the standard alphabet with `+` and `/`, filled up with `=` to a multiple of 4 |
| `base64.decode(s: Str) -> Bytes fails DecodeError` | the standard alphabet, with or without the `=` at the end |
| `base64.url_encode(b: Bytes) -> Str` | the alphabet for addresses, with `-` and `_`, and without `=` |
| `base64.url_decode(s: Str) -> Bytes fails DecodeError` | the alphabet for addresses, with or without the `=` at the end |

```tsootr
val data = b"\xfb\xefHi";
println("{base64.encode(data)} {base64.url_encode(data)}");
_ = base64.url_decode("++9IaQ") catch { e => { println(e); b"" } };
// Output:
// ++9IaQ== --9IaQ
// invalid base64 at byte 0: this character isn't a digit
```

## `hex`

| Signature | Description |
|---|---|
| `hex.encode(b: Bytes) -> Str` | two digits for each byte, in lower case |
| `hex.decode(s: Str) -> Bytes fails DecodeError` | upper and lower case |

## `base32`

The alphabet of RFC 4648: `A` to `Z` and `2` to `7`. Apps for one-time codes use it for their keys.

| Signature | Description |
|---|---|
| `base32.encode(b: Bytes, padding: Bool = true) -> Str` | in upper case, filled up with `=` to a multiple of 8 |
| `base32.decode(s: Str) -> Bytes fails DecodeError` | upper and lower case, with or without the `=` at the end |

## `base58`

The alphabet of Bitcoin: digits and letters without `0`, `O`, `I` and `l`.

| Signature | Description |
|---|---|
| `base58.encode(b: Bytes) -> Str` | each zero byte at the start becomes a `1` |
| `base58.decode(s: Str) -> Bytes fails DecodeError` | fails for more than 1,000 characters |

It treats the data as one large number, so the time grows with the square of the length. Use it for short values, such as keys and identifiers. It has no checksum, so a typing mistake isn't noticed.

## `base85`

| Signature | Description |
|---|---|
| `base85.encode(b: Bytes) -> Str` | the alphabet that Git and Python (`b85encode`) use. It has no quotes and no `\`, so the text can stand in a string |
| `base85.decode(s: Str) -> Bytes fails DecodeError` | reads it |
| `base85.ascii85_encode(b: Bytes) -> Str` | the alphabet of PostScript and PDF, with `z` for four zero bytes, and without `<~` and `~>` around it |
| `base85.ascii85_decode(s: Str) -> Bytes fails DecodeError` | reads it. White space is allowed here, because PDF files have it, and `!!!!!` for four zero bytes |

## `pem`

The format of files with keys and certificates: base64 between two lines that name the content.

| Signature | Description |
|---|---|
| `pem.encode(block: Pem) -> Str` | the block, with lines of 64 characters |
| `pem.encode_all(blocks: List<Pem>) -> Str` | several blocks, one after the other |
| `pem.decode(text: Str) -> Pem fails DecodeError` | the only block in the text. None, or more than one, is an error |
| `pem.decode_all(text: Str) -> List<Pem> fails DecodeError` | every block, in order; an empty list if there is none |
| `Pem { label: Str, data: Bytes }` | the name in the first line, such as `CERTIFICATE`, and the content |

```tsootr
val text = """
    issued by the example CA
    -----BEGIN PUBLIC KEY-----
    ZXhhbXBsZSBrZXkgYnl0ZXM=
    -----END PUBLIC KEY-----
    """;
val key = try pem.decode(text);
println("{key.label}: {key.data.len()} bytes");
println("{key:?}");
print(pem.encode(key));
// Output:
// PUBLIC KEY: 17 bytes
// Pem { label: "PUBLIC KEY", data: 17 bytes }
// -----BEGIN PUBLIC KEY-----
// ZXhhbXBsZSBrZXkgYnl0ZXM=
// -----END PUBLIC KEY-----
```

- Text outside of the blocks is skipped. Files with certificates often have a description there.
- Inside a block, lines may have any length, and end with `\n` or `\r\n`.
- Blocks with header lines, such as `Proc-Type: 4,ENCRYPTED`, are an error: this old way to encrypt a key isn't safe.
- `Debug` shows only the length of the data, because it may be a private key.

## Errors

```tsootr fragment
// declared in std/encoding
@derive(Error, Eq, Debug)
@{ msg: "invalid {format} at byte {at}: {reason}" }
struct DecodeError { format: Str, at: Int, reason: Str }
```

`format` is the name of the module, and `at` the position in the text, from 0 on. The message doesn't contain the text, which may be a secret.

## Testing

Every function here is pure: tests call them directly. A property test checks that `base64.decode(base64.encode(b)) == b` for any `b` ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [net/url](url.md) for addresses and `%20`, and [data/csv](csv.md) for tables.
- [json](json.md), [xml](xml.md), [toml](toml.md), [yaml](yaml.md) and [wire](wire.md) for structured formats.
- [str](str.md#bytes-and-bytesbuilder) for `Bytes`.
- [crypto](crypto.md#random-tokens) for tokens.

## Design rationale

- **A module for each encoding.** A program imports only what it uses, and `hex.decode` says which encoding is meant.
- **Strict by default.** Readers that skip what they don't understand accept many texts for the same bytes. That has broken signature checks before.
- **Two alphabets for base64, two names.** Mixing them up is a common mistake. `url_encode` says where its text can go.
