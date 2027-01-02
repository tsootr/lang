# Cryptography: `std/crypto`

Hashes, message authentication, encryption, signatures, passwords, secret tokens and JSON Web Tokens. The module offers **one recommended choice per task**, with safe defaults, so that the obvious code is also the secure code.

```tsootr
import std/crypto;
import std/crypto.{sha256, Sha256};
import std/crypto/hmac;
import std/crypto/token;
```

A service that is called by another one checks that the message really comes from there. Both know a secret, and the sender puts a code made from it into a header:

```tsootr
import std/encoding/hex;

/// Checks the header `X-Hub-Signature-256` of a message from GitHub.
fn is_genuine(secret: Str, body: Bytes, header: Str) -> Bool {
    val written = header.strip_prefix("sha256=") ?? return false;
    val tag = hex.decode(written) catch { _ => return false };
    hmac.verify(secret.to_bytes(), body, tag: tag)
}

val secret = "It's a Secret to Everybody";
val header = "sha256=757107ea0eb2509fc211221cce984b8a37570b6d7586c22c46f4379c8b043e17";
println(is_genuine(secret, b"Hello, World!", header));
println(is_genuine(secret, b"Hello, World?", header));
println(sha256("abc"));
println(token.url_safe(32).len());
// Output:
// true
// false
// ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
// 43
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) and [18 — Constant-time code](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#constant-time-code).

**No outside expert has reviewed this code yet.** It is tested with the published test vectors of each standard and compared with OpenSSL. That finds wrong results, but not every weakness. Until a review has taken place, don't rely on it alone where a mistake would do great harm.

## Which function to use

| Task | Use | Notes |
|---|---|---|
| a session id, API key, reset link | `token.url_safe(32)` | 32 random bytes is plenty |
| check that a message wasn't changed and comes from somebody who knows the key | `hmac.sign`, `hmac.verify` | HMAC-SHA-256 |
| a checksum or content id | `sha256` | not for passwords |
| the same for very large data | `blake3` | faster than `sha256`, but fewer other programs know it |
| compare secrets | `crypto.equal` | takes the same time whether or not they match |
| store a password | `password.hash`, `password.verify` | argon2id; never a plain hash |
| sign something that others check, such as a release | `signature.sign`, `signature.verify` | Ed25519; they need only the public key |
| encrypt data that is stored | `aead.encrypt`, `aead.decrypt` | XChaCha20-Poly1305 |
| a token that another service checks without asking you | `jwt.sign`, `jwt.verify` | short-lived; a shared key between your own services, Ed25519 or ES256 when others check it |
| two-factor codes from an authenticator app | `TotpSecret.generate`, `totp.verify` | 6 digits, 30 seconds |
| "sign in with" an identity provider | `oidc.Client` (*planned*) | OpenID Connect, with PKCE |

## Hashing

| Signature | Description |
|---|---|
| `sha256(data: Bytes) -> Digest` | 32 bytes; the usual choice |
| `sha384(data: Bytes) -> Digest`, `sha512(data: Bytes) -> Digest` | 48 and 64 bytes, where a format asks for them |
| `blake3(data: Bytes) -> Digest` | 32 bytes |
| `Sha256.new() -> Sha256` | for data that comes in parts: `fn update(mut self, data: Bytes) -> ()`, `fn finish(self) -> Digest`. `Sha384`, `Sha512` and `Blake3` have the same shape |
| `fn to_hex(self) -> Str`, `fn to_bytes(self) -> Bytes` | on `Digest`. It is shown as lowercase hexadecimal |

A string literal can be given where `Bytes` is expected; for a `Str` in a variable, write `sha256(text.to_bytes())`.

```tsootr
mut h = Sha256.new();
for part in ["a", "bc"] { h.update(part.to_bytes()); }
println(h.finish() == sha256("abc"));
// Output: true
```

`Digest` is `Eq`, `Ord`, `Hash` and `Copy`. Its `==` takes the same time wherever the first difference is.

**A hash doesn't say who made it.** Everybody can calculate `sha256(secret + message)` for a longer message once they have seen one such hash, also without the secret. Use `hmac.sign`.

SHA-1 and MD5 aren't offered: others can make two inputs with the same hash.

## Message authentication

| Signature | Description |
|---|---|
| `hmac.sign(key: Bytes, data: Bytes) -> Bytes` | HMAC-SHA-256: 32 bytes |
| `hmac.verify(key: Bytes, data: Bytes, tag: Bytes) -> Bool` | compares in constant time; `false` for a tag that hasn't 32 bytes |
| `crypto.equal(a: Bytes, b: Bytes) -> Bool` | compares in constant time. The length isn't secret: `false` at once when it differs |

The key has any length, because the sender of a message often chooses it. For a key of your own, take 32 random bytes: `rand.bytes(32)` ([os](os.md#randomness-rand-capability-rand)). An empty key panics, since it is nearly always a setting that is missing, and anybody could sign with it.

## Random tokens

| Signature | Description |
|---|---|
| `token.url_safe(bytes: Int = 32) -> Str with Rand` | random bytes as base64url without padding: 43 characters for 32 bytes |
| `token.hex(bytes: Int = 32) -> Str with Rand` | the same in lowercase hexadecimal: 64 characters for 32 bytes |

Fewer than 16 bytes panic: such a token can be guessed. For a short code that isn't a secret, use `rand` ([os](os.md#randomness-rand-capability-rand)), which also has `rand.bytes` for keys.

`Rand` is a cryptographically secure generator in production; with `SeededRand` in tests, tokens are repeatable.

## Constant-time operations

Code that handles secrets (keys, tokens, password hashes) can leak them through **timing**: if comparing a token stops at the first wrong byte, an attacker who measures response times learns how many leading bytes were right, and can guess the token one byte at a time. The same happens when a branch (`if`, `match`) or a list index depends on a secret value, because the processor takes different paths or touches different memory.

The functions of `std/crypto/ct` are written without branches and without memory accesses that depend on the values. `crypto.equal` and `hmac.verify` are built on them; use them directly when writing cryptographic code yourself ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#constant-time-code)).

```tsootr
import std/crypto/ct;

val stored = b"a1b2c3d4";
val given = b"a1b2c3d5";
if ct.eq(stored, given).reveal() { println("match"); } else { println("no match"); }
println(ct.select(ct.less(3, 5), 10, 20));
// Output:
// no match
// 10
```

| Signature | Description |
|---|---|
| `ct.eq(a: T, b: T) -> ct.Choice` | `a` and `b` are equal. `T` is an integer type, `[Byte; N]` or `Bytes`. The length of `Bytes` isn't secret |
| `ct.is_zero(a: T) -> ct.Choice` | the integer is 0, or every byte is |
| `ct.less(a: T, b: T) -> ct.Choice` | `a < b`, for integers |
| `ct.select(c: ct.Choice, a: T, b: T) -> T` | `a` if `c` is true, otherwise `b`; for the same types as `ct.eq`. `Bytes` of different lengths panic |
| `ct.lookup(table: [T; N], i: Int) -> T` | reads `table[i]` by reading every entry, so the position doesn't show; for integers. Panics when there is no such entry |
| `fn and(self, o: Choice) -> Choice`, `or`, `not` | combine results without branching |
| `fn reveal(self) -> Bool` | turns the result into an ordinary `Bool`, at the point where branching on it is safe (usually the final answer) |

`ct.Choice` is a separate type so that a secret comparison can't be used in an `if` by accident: `if ct.eq(a, b) { … }` is a type error, `if ct.eq(a, b).reveal() { … }` says where the secret becomes public.

**What is guaranteed:** the tests of both compilers run a release build of these functions with several secrets, one processor instruction at a time, and fail when the secrets don't lead to exactly the same instructions ([tools/constant-time](../../tools/constant-time/trace.py)). No optimisation brings one back, also in code of yours ([R3154](../rules/R3154.md)). *Planned:* the lint `secret-branch`, which warns when a value of a type marked `@secret` is used in a condition or as an index. When `tsootr run` interprets a program, nothing about its time is guaranteed.

`BigInt` from [math](math.md#bigint) is not constant time; cryptographic code does its arithmetic on fixed-size integers with these functions.

## Passwords

Never store a password, only a hash of it. `password.hash` uses argon2id, which is slow on purpose: somebody who steals the database has to spend the same time and memory on every guess.

```tsootr
import std/crypto/password;
import std/crypto/password.{PasswordHash};

struct User { email: Str, password_hash: PasswordHash }

@derive(Error, Debug)
variant AuthError {
    @{ msg: "wrong email or password" }
    WrongPassword,
}

fn login(user: Option<User>, plain: Str) -> Str fails AuthError with Rand {
    val right = match user {
        some(u) => password.verify(plain, u.password_hash),
        // Takes as long as `verify`, so the time doesn't tell who has an account.
        none => password.refuse(plain),
    };
    if !right { fail .WrongPassword; }
    token.url_safe(32)                              // the new session id
}

val hash = password.hash("correct horse battery");  // with a random salt
println("{hash}");                                  // hashes are hidden when shown
val ada = User { email: "ada@example.com", password_hash: hash };
println((try login(some(ada), "correct horse battery")).len());
println(login(none, "guess") catch { e => "{e}" });
// Output:
// ***
// 43
// wrong email or password
```

| Signature | Description |
|---|---|
| `password.hash(plain: Str) -> PasswordHash with Rand` | the hash, with a random salt of 16 bytes |
| `password.verify(plain: Str, hash: PasswordHash) -> Bool` | whether it is the password of this hash |
| `password.refuse(plain: Str) -> Bool` | always `false`, after the time that `verify` takes with a hash of today. For a login with an unknown name |
| `password.needs_rehash(hash: PasswordHash) -> Bool` | whether the hash is weaker than one that `password.hash` makes today |
| `PasswordHash.parse(s: Str) -> PasswordHash fails CryptoError` | from the text in the database; fails with `.BadHash` |
| `fn reveal(self) -> Str` | the text for the database, such as `$argon2id$v=19$m=19456,t=2,p=1$…` |

**What it costs:** each call of `hash`, `verify` and `refuse` uses 19 MiB of memory, two passes over it and one thread. These are the values that OWASP recommends. It keeps one processor busy for about a tenth of a second. In a debug build, it can take a second.

**Limit how many run at once.** Otherwise, a hundred logins at the same time need 2 GB. A [`Semaphore`](sync.md) with as many permits as there are processors is enough, together with a limit on the attempts for each account:

```tsootr fragment
import std/sync.{Semaphore};

val logins = Semaphore.new(os.cpus());
val right = logins.acquire(fn() => password.verify(plain, user.password_hash));
```

**The text has the usual form,** which other programs and languages write too. `verify` uses the values in it, so hashes from elsewhere and older ones keep working. They must be of argon2id, and within these limits, because whoever can write to the database could otherwise use up the memory of the server:

| Value | Limits |
|---|---|
| memory (`m`) | 8 KiB for each lane to 256 MiB |
| passes (`t`) | 1 to 16 |
| lanes (`p`) | 1 to 16. They are calculated one after the other |
| salt, hash | 8 to 64 bytes, 16 to 64 bytes |

**To make old hashes stronger,** hash the password again after a successful login, the only time when the program knows it:

```tsootr
// From an older program, which used less memory.
val stored = "$argon2id$v=19$m=8192,t=1,p=1$MDEyMzQ1Njc4OWFiY2RlZg$Qd/uPU2dNuqz/ljLQKUryhqKULDfO/egRNHbpCY1GDk";
mut hash = try stored.parse<PasswordHash>();
val plain = "correct horse battery";
if password.verify(plain, hash) && password.needs_rehash(hash) {
    hash = password.hash(plain);                    // store `hash.reveal()`
}
println(hash.reveal().starts_with("$argon2id$v=19$m=19456,t=2,p=1$"));
// Output:
// true
```

`needs_rehash` is `true` if the hash has less memory, fewer passes, a shorter salt or a shorter result.

**Every character counts.** A password may have any length, and nothing is cut off or changed. The same letter can have several forms in Unicode, such as `é` as one or as two characters, and these are different passwords.

**Timing:** the comparison takes the same time wherever the first difference is. Argon2id itself reads memory at places that depend on the password in its later part. That belongs to the algorithm, and makes guessing with special hardware expensive.

`PasswordHash` is shown as `***`, also by `Debug`, and can't be written as JSON. There is no `==` for it: two hashes of the same password differ.

## Encryption

`aead.encrypt` hides data and makes every change to it visible. Use it for what others must not read in a database, a file or a cookie.

```tsootr
import std/crypto.{SecretKey};
import std/crypto/aead;

val key = SecretKey.generate();
val sealed = aead.encrypt(key, b"IBAN FR76 3000 6000", context: b"customer-42");
println(try Str.from_utf8(try aead.decrypt(key, sealed, context: b"customer-42")));
// Somebody moved it to another customer.
val moved = aead.decrypt(key, sealed, context: b"customer-43") catch { e => { println(e); b"" } };
println(moved.len());
// Output:
// IBAN FR76 3000 6000
// decryption failed: the data or its context was changed, or the key is wrong
// 0
```

| Signature | Description |
|---|---|
| `aead.encrypt(key: SecretKey, plain: Bytes, context: Bytes = b"") -> Bytes with Rand` | the encrypted data, 40 bytes longer than `plain` |
| `aead.decrypt(key: SecretKey, sealed: Bytes, context: Bytes = b"") -> Bytes fails CryptoError` | fails with `.DecryptFailed` when the data or the context was changed, or the key is another one. It doesn't say which |

**The context** is not in the result and not secret, but `decrypt` needs the same one. Give it what the data belongs to, such as the id of the record. Otherwise, somebody who can write to the database could exchange the encrypted values of two customers.

**What stays visible** is the length of the data, and when it was written. Two results of the same data differ, so nobody sees that it is the same.

**All the data is in memory at once.** `decrypt` gives nothing before it has checked everything. For a large file, encrypt parts of it, and put the name of the file, the number of the part and whether it is the last one into the context.

**The format** is that of XChaCha20-Poly1305 in other libraries, such as libsodium: a random nonce of 24 bytes, the encrypted data, and a tag of 16 bytes. The nonce is so long that two random ones are never the same in practice, so one key is enough for any number of messages.

### Keys

| Signature | Description |
|---|---|
| `SecretKey.generate() -> SecretKey with Rand` | 32 random bytes |
| `SecretKey.from_bytes(b: Bytes) -> SecretKey fails CryptoError` | fails with `.InvalidKey` unless there are 32 bytes |
| `SecretKey.parse(s: Str) -> SecretKey fails CryptoError` | from base64, such as the output of `openssl rand -base64 32`. So an option of [cli](cli.md) can be a `SecretKey` |
| `fn reveal(self) -> Bytes` | the bytes, to store them |

A key is shown as `***`, also by `Debug`, and can't be written as JSON. `==` takes the same time wherever the first difference is. Keep the key apart from the data: in a variable of the environment or in the secret store of the hosting provider, never in the source code.

A password isn't a key, because others can guess it: [`password`](#passwords) checks passwords.

**To change a key,** encrypt with the new one, and when `decrypt` fails with it, try the old one until everything is written again.

The memory of a key isn't erased when the program is done with it. Somebody who can read the memory of the process finds it there.

## Signatures

`signature.sign` makes a code that only the owner of a secret key can make, and that everybody can check with the public key. Use it when those who check must not be able to sign: for releases of a program, licences, or messages to many receivers.

```tsootr
import std/crypto.{sha256};
import std/crypto/signature;
import std/crypto/signature.{PublicKey, SigningKey};

// Once, by the publisher. The program that installs updates contains the public key.
val secret = SigningKey.generate();
val public = secret.public_key();

// For each release
val file = b"the bytes of app-1.4.0.tar";
val statement = "release app 1.4.0 {sha256(file)}".to_bytes();
val sig = signature.sign(secret, statement);

// In the program that installs it
println(signature.verify(public, statement, signature: sig));
println(signature.verify(public, b"release app 9.9.9", signature: sig));
println(secret);
// Output:
// true
// false
// ***
```

| Signature | Description |
|---|---|
| `signature.sign(key: SigningKey, data: Bytes) -> Bytes` | an Ed25519 signature: 64 bytes. The same key and data always give the same one |
| `signature.verify(key: PublicKey, data: Bytes, signature: Bytes) -> Bool` | `false` for a signature that doesn't fit, whatever the reason, also when it hasn't 64 bytes |

**`hmac` or `signature`?** With [`hmac`](#message-authentication), both sides know the same key, so each of them could have made the code. That is enough between two services of your own, and much faster. With a signature, a stolen public key is worth nothing, because it isn't secret.

**Say in the data what it is for,** as `release app 1.4.0` does above. A signature says only that the owner of the key signed these bytes. If one key signs both licences and releases, and the data doesn't say which, somebody can present one as the other. An old signature stays valid too, so add a version or a date if that matters.

**All the data is in memory at once.** For a large file, sign its hash, as in the example.

### Keys for signatures

| Signature | Description |
|---|---|
| `SigningKey.generate() -> SigningKey with Rand` | a new secret key |
| `SigningKey.from_bytes(b: Bytes) -> SigningKey fails CryptoError` | fails with `.InvalidKey` unless there are 32 bytes |
| `SigningKey.from_pem(text: Str) -> SigningKey fails CryptoError` | from a file that `openssl genpkey -algorithm ed25519` wrote |
| `fn public_key(self) -> PublicKey` | the key for those who check |
| `fn reveal(self) -> Bytes` | the 32 bytes, to store them |
| `fn to_pem(self) -> Str` | the secret key for a file that other programs read |
| `PublicKey.from_bytes(b: Bytes) -> PublicKey fails CryptoError` | fails with `.InvalidKey` unless the 32 bytes are a usable key |
| `PublicKey.from_pem(text: Str) -> PublicKey fails CryptoError` | from a file that `openssl pkey -pubout` wrote |
| `fn to_bytes(self) -> Bytes`, `fn to_pem(self) -> Str` | the public key for other programs |

Both types have `parse`, which reads base64. So a key can come from a variable of the environment or an option of [cli](cli.md). A `SigningKey` is shown as `***`, also by `Debug`, and can't be written as JSON. A `PublicKey` is shown in base64, and JSON and TOML have it in this form too.

```tsootr
import std/crypto/signature.{PublicKey};

val public = try PublicKey.from_pem("""
    -----BEGIN PUBLIC KEY-----
    MCowBQYDK2VwAyEAA6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg=
    -----END PUBLIC KEY-----
    """);
println(public);
println(try PublicKey.parse("{public}") == public);
// Output:
// A6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg=
// true
```

- **Only Ed25519 keys can be read,** and only secret keys without a password. Keys of another kind give `.InvalidKey`, and the error never shows a part of the key.
- **`verify` is strict.** A signature can't be changed into another valid one, and the few public keys for which one signature fits many messages are refused. Signatures of other programs that follow the standard ([RFC 8032](https://www.rfc-editor.org/rfc/rfc8032)) are accepted.
- **Changing a key** takes a while, because the old public key is in programs that are already installed. Publish the new public key, signed with the old key, before you use it.

## JSON Web Tokens

A JSON Web Token (JWT) is a small text that says something, such as "this is user 7", and is signed. Whoever has the key can check it without a database and without asking who made it.

```tsootr
import std/crypto.{SecretKey};
import std/crypto/jwt;
import std/crypto/jwt.{JwtError, JwtKey};
import std/testing.{FakeClock, SeededRand};

@derive(Data)
struct Claims { sub: Str, role: Str }

test "a token is valid for 15 minutes" {
    val clock = FakeClock.at("2026-03-01T09:00:00Z");
    using Clock = clock, Rand = SeededRand.new(7) {
        val key = JwtKey.hs256(SecretKey.generate());
        val t = jwt.sign(Claims { sub: "user-7", role: "admin" }, key: key, ttl: 15m);
        expect_eq((try jwt.verify<Claims>(t, key: key)).role, "admin");

        clock.advance(15m);
        expect_err(jwt.verify<Claims>(t, key: key), .Expired(..));
    }
}
```

| Signature | Description |
|---|---|
| `jwt.sign<T: Data>(claims: T, key: JwtKey, ttl: Duration, issuer: Option<Str> = none, audience: Option<Str> = none) -> Str with Clock` | the token. It adds the time (`iat`), the end (`exp`) and, if they are given, `iss` and `aud` |
| `jwt.verify<T: Data>(token: Str, key: JwtKey, issuer: Option<Str> = none, audience: Option<Str> = none, leeway: Duration = 0s) -> T fails JwtError with Clock` | the claims, if the signature, the times, the issuer and the audience are right |
| `jwt.verify_any<T: Data>(token: Str, keys: List<JwtKey>, …) -> T fails JwtError with Clock` | the same with several keys, such as those of an identity provider or the old and the new one |
| `jwt.to_jwks(keys: List<JwtKey>) -> Str` | the public keys as JSON, for those who check your tokens |

**Is a token what you need?** For people who sign in to your own website, use a [session](http.md#sessions). A token can't be taken back: it stays valid until it expires, even if the user signs out or loses their rights. So let it live for minutes, not days.

**Everybody can read a token.** It is signed, but not encrypted. Don't put anything secret into it.

`jwt.sign` panics if the claims aren't an object, if they have `iat`, `exp`, `iss` or `aud` themselves, if `ttl` isn't positive, or if the key can only check. A type for `verify` can have these fields to read them, for example `exp: Int`.

**What `verify` checks,** in this order:

1. The token has at most 16 KiB and the usual form: three parts in base64, without padding.
2. The algorithm in the token is the one of the key. The token never chooses it, and `none` doesn't exist.
3. The signature is right. Only then are the claims read.
4. `exp` is there and hasn't been reached, and `nbf`, if there is one, has. `leeway` allows for clocks that differ: for tokens of other services, `1m` is usual.
5. `iss` is the issuer, if one is given.
6. `aud` contains the audience. If the token has an `aud` and no audience is given, or the other way round, it is refused: the token is probably meant for another service.

Keys and addresses that a token brings along (`jwk`, `jku`, `x5u`) are ignored, and a token with `crit`, which asks for extensions, is refused.

### Keys for tokens

| Signature | Description |
|---|---|
| `JwtKey.hs256(key: SecretKey) -> JwtKey` | one secret key for both sides (HMAC-SHA-256). Who can check can also sign |
| `JwtKey.hs256_from_bytes(key: Bytes) -> JwtKey fails CryptoError` | the same with a key of another program. It needs at least 32 bytes |
| `JwtKey.ed25519(key: SigningKey) -> JwtKey` | signs with a [key for signatures](#keys-for-signatures). Others need only the public key |
| `JwtKey.from_pem(text: Str) -> JwtKey fails CryptoError` | from a file with a secret or a public key: Ed25519, P-256 (ES256), or a public RSA key (RS256) |
| `JwtKey.from_jwks(text: Str) -> List<JwtKey> fails CryptoError` | the public keys that another service publishes. Keys that can't be used here are left out, such as those of other kinds or for other purposes |
| `fn with_id(self, id: Str) -> JwtKey` | the same key with a name, which a token carries as `kid` |

- **ES256** is there because some services demand it, such as Apple's. Between programs of your own, take `hs256` or `ed25519`.
- **RSA keys only check.** Many identity providers sign with RS256. PS256, ES384 and other algorithms aren't supported.
- **`verify_any`** tries the keys that have the algorithm of the token, and only the one with its name if the token and the key both have one.
- A key is shown as `***`, and `to_jwks` panics for a shared key, which must not be published.

**To change a key,** give the new one another name and pass both to `verify_any`. Sign with the new one, and drop the old one when its last token has expired.

## One-time codes (TOTP)

Authenticator apps show a code of 6 digits that changes every 30 seconds. The server and the app share a secret, and both calculate the code from it and the time ([RFC 6238](https://www.rfc-editor.org/rfc/rfc6238)). So a stolen password alone isn't enough to sign in.

```tsootr
import std/crypto/totp;
import std/crypto/totp.{TotpSecret};
import std/testing.{FakeClock};

test "each code works once" {
    using Clock = FakeClock.at("1970-01-01T00:00:59Z") {
        // Usually `TotpSecret.generate()`. This one is from the standard.
        val secret = try TotpSecret.parse("GEZD GNBV GY3T QOJQ GEZD GNBV GY3T QOJQ");
        expect_eq(totp.code(secret), "287082");

        val step = totp.verify(secret, "287 082", last_used: none);
        expect_eq(step, some(1));                       // store it with the user
        expect_eq(totp.verify(secret, "287082", last_used: step), none);
    }
}
```

| Signature | Description |
|---|---|
| `totp.verify(secret: TotpSecret, code: Str, last_used: Option<Int>, window: Int = 1) -> Option<Int> with Clock` | the number of the 30 seconds that the code belongs to, or `none` if it is wrong or was used. Spaces in the code don't matter |
| `totp.code(secret: TotpSecret) -> Str with Clock` | the code that the app shows now, for tests and for programs that sign in themselves |
| `totp.uri(secret: TotpSecret, issuer: Str, account: Str) -> Str` | the address `otpauth://…` that apps read from a QR code |
| `TotpSecret.generate() -> TotpSecret with Rand` | 20 random bytes |
| `TotpSecret.from_bytes(b: Bytes) -> TotpSecret fails CryptoError` | from another program. It needs at least 16 bytes |
| `fn reveal(self) -> Bytes`, `fn to_base32(self) -> Str` | the secret, to store it, and as text for users who can't scan a QR code |

`TotpSecret.parse` reads base32, with or without spaces and in capitals or not. A secret is shown as `***` and can't be written as JSON.

**To switch it on for a user:**

1. Make a secret, and show `totp.uri` as a QR code and `to_base32` as text. The library can't draw QR codes, so that needs a package or a script on the page. Never send the address to a website that draws them, because it contains the secret.
2. Ask for a first code and check it. Only then save the secret, encrypted with [`aead.encrypt`](#encryption): unlike a password, the server needs it in the clear.
3. Give the user a few codes for the case that the phone is lost, made with `token.url_safe` and stored as `sha256`.

**To check a code:**

- **Store the number that `verify` returns,** and pass it as `last_used` the next time. Otherwise, somebody who sees a code can use it again. Do both in one transaction, so that two requests at the same time can't use the same code.
- **Limit the attempts** for each user, for example to five in 15 minutes. There are only a million codes, and three are valid at a time.
- **`window`** is how many codes before and after the current one are right, because clocks differ. It can be 0 to 10; otherwise, `verify` panics.

Six digits, 30 seconds and SHA-1 are fixed, because many apps ignore other settings without a word. SHA-1 is safe for this purpose. The codes don't protect against a false website that passes them on at once.

## Signing in with an identity provider (OpenID Connect)

*Planned.*

`std/crypto/oidc` lets people sign in to your website with an account they have elsewhere: with their company, or with a service such as Google. Your server never sees their password. The browser goes to the provider, and comes back with a code. The server exchanges the code for a signed statement about who it is.

```tsootr fragment
import std/crypto/oidc;
import std/net/url.{url};
import std/secret.{Secret};
import std/testing.{FakeClock, FakeNet, FakeProvider, SeededRand};

test "somebody signs in" {
    val provider = FakeProvider.new("https://id.test");
    val clock = FakeClock.at("2027-03-01T12:00:00Z");
    using Net = provider.on(FakeNet.new()), Clock = clock, Rand = SeededRand.new(1) {
        val client = try oidc.Client.discover(
            "https://id.test",
            client_id: "shop",
            client_secret: some(Secret.new("s3cret")),
            redirect: url"https://shop.test/auth/callback",
        );
        // 1. Send the browser to `to`, and keep `pending` in its session.
        val (to, pending) = client.authorize(["email"]);
        // 2. It comes back to the address of `redirect`, with a query.
        val back = provider.sign_in(to, subject: "user-7", email: "ana@shop.test");
        val who = try client.finish(back.pairs(), pending);
        expect_eq(who.subject, "user-7");
        expect_eq(who.email, some("ana@shop.test"));
    }
}
```

In a web service, the two steps are two handlers. They use a [session](http.md#sessions) of the application, and `client` is made once, at the start:

```tsootr fragment
fn start(mut session: Session<Auth>) -> Response with Rand, Clock {
    val (to, pending) = client.authorize(["email"]);
    session.data.pending = some(pending);
    Response.redirect("{to}")
}

fn callback(req: Request, mut session: Session<Auth>) -> Response fails oidc.Error with Net, Clock {
    val pending = session.data.pending.take() ?? fail oidc.Error.NoPendingLogin;
    val who = try client.finish(req.query_all(), pending);
    session.renew();
    session.data.user = some(who.subject);
    Response.redirect("/")
}
```

| Signature | Description |
|---|---|
| `oidc.Client.discover(issuer: Str, client_id: Str, client_secret: Option<Secret>, redirect: Url, http: http.Client = http.Client.default()) -> Client fails oidc.Error with Net, Clock` | reads how the provider works from `{issuer}/.well-known/openid-configuration` |
| `fn authorize(self, scopes: List<Str>, extra: Map<Str, Str> = [:]) -> (Url, Pending) with Rand, Clock` | where to send the browser, and what to keep until it comes back. `openid` is always asked for; `extra` adds to the query, such as `"prompt": "select_account"` |
| `fn finish(self, query: Map<Str, List<Str>>, pending: Pending) -> Identity fails oidc.Error with Net, Clock` | checks the answer, exchanges the code, and checks the statement |
| `fn refresh(self, token: Secret) -> Tokens fails oidc.Error with Net, Clock` | a new access token, for calling services of the provider |
| `oidc.client_credentials(token_url: Url, client_id: Str, client_secret: Secret, scopes: List<Str>, http: http.Client = http.Client.default()) -> Tokens fails oidc.Error with Net, Clock` | an access token for a program that calls a service without any user |

| Type | Fields |
|---|---|
| `Identity` | `subject: Str`, `email: Option<Str>`, `email_verified: Bool`, `name: Option<Str>`, `claims: Json` (everything in the statement), `tokens: Tokens` |
| `Tokens` | `access: Secret`, `refresh: Option<Secret>`, `expires_at: Option<Time>` |
| `Pending` | nothing to read. It is `Data`, so every session store can keep it, and it is shown as `***` |

**Find the user by `subject`,** together with the issuer if you offer several providers. It never changes. An email address can get another owner, and with `email_verified: false` the provider doesn't even know whether it belongs to this person.

**What `finish` checks:**

1. The browser that comes back is the one that was sent (`state`), within 10 minutes, and the answer is from this provider if it names one (`iss`).
2. The code is used by the program that asked for it (PKCE with SHA-256).
3. The statement is signed with a key of the provider: RS256, ES256 or Ed25519. If its key is unknown, the client reads the keys of the provider again, at most once a minute.
4. It is from this issuer, for this `client_id`, still valid with one minute for clocks that differ, and made for this sign-in (`nonce`).

- **Take `pending` out of the session,** as above, so that it is used once.
- **Every address must be `https`.** Only `localhost`, `127.0.0.1` and `[::1]` may be `http`, for development.
- **The issuer must be exactly the one in the statements.** With Microsoft, use the address of your own organisation: the shared `common` address names another issuer for each organisation, and is refused.
- **Signing out** ends the session with your website, not the one with the provider.
- **Providers without OpenID Connect** aren't supported. GitHub, for example, offers only OAuth for people who sign in.

### Testing sign-ins

`FakeProvider` of [testing](testing.md) is a provider in memory:

| Signature | Description |
|---|---|
| `FakeProvider.new(issuer: Str) -> FakeProvider` | a provider with a key of its own. It accepts every `client_id` and secret |
| `fn on(self, own net: FakeNet) -> FakeNet` | makes it reachable in this network |
| `fn sign_in(self, to: Url, subject: Str, email: Option<Str> = none) -> Url` | what the person does in the browser: the address with which they come back |
| `fn refuse(self, to: Url, error: Str = "access_denied") -> Url` | the same for somebody who says no |

## Building blocks

Everything in this module is written in Tsootr. The few processor instructions it needs (AES, and carry-less multiplication for GCM) come from [crypto/raw](crypto-raw.md), which only the library can use for now.

## Errors

`CryptoError` has `DecryptFailed`, `InvalidKey` and `BadHash`. `oidc.Error` is *planned*.

```tsootr fragment
// declared in std/crypto
@derive(Error, Debug)
variant CryptoError {
    @{ msg: "decryption failed: the data or its context was changed, or the key is wrong" }
    DecryptFailed,

    @{ msg: "invalid key: {reason}" }
    InvalidKey(reason: Str),

    @{ msg: "invalid password hash: {reason}" }
    BadHash(reason: Str),
}

@derive(Error, Problem, Debug)
variant Error {                                   // std/crypto/oidc
    @{ status: 400, msg: "no sign-in in progress for this session" }
    NoPendingLogin,

    @{ status: 400, msg: "this sign-in was begun by another browser, or too long ago" }
    StateMismatch,

    @{ status: 401, msg: "the identity provider refused the sign-in: {error}" }
    Denied(error: Str, description: Option<Str>),

    @{ status: 401, msg: "can't trust the statement of the identity provider: {reason}" }
    InvalidToken(reason: Str),

    @{ status: 502, msg: "could not reach the identity provider: {cause}", source: cause }
    Unreachable(cause: http.Error),

    @{ status: 502, msg: "can't use this identity provider: {reason}" }
    Unusable(reason: Str),
}

@derive(Error, Problem, Debug)
variant JwtError {                                // std/crypto/jwt
    @{ status: 401, msg: "malformed token" }
    Malformed,

    @{ status: 401, msg: "the token isn't signed with a known key" }
    BadSignature,

    @{ status: 401, msg: "the token expired at {at}" }
    Expired(at: Time),

    @{ status: 401, msg: "the token isn't valid before {at}" }
    NotYetValid(at: Time),

    @{ status: 401, msg: "the token is from another issuer" }
    WrongIssuer,

    @{ status: 401, msg: "the token is meant for another service" }
    WrongAudience,

    @{ status: 401, msg: "the claims don't fit: {cause}", source: cause }
    WrongClaims(cause: json.DecodeError),
}
```

## Testing

With `SeededRand` ([testing](testing.md#fakes)) tokens are repeatable, so a test can compare them:

```tsootr
import std/testing.{SeededRand};

test "tokens are repeatable" {
    mut made: List<Str> = [];
    for _ in 0..2 { using Rand = SeededRand.new(7) { made.push(token.url_safe()); } }
    expect_eq(made[0], made[1]);
}
```

With `FakeClock`, a test doesn't have to wait until a token expires or a code changes. The examples of [tokens](#json-web-tokens) and [one-time codes](#one-time-codes-totp) show it.

## See also

- [crypto-raw](crypto-raw.md) for the primitives this module is built from.
- [tls](tls.md) for encrypted connections.
- [http](http.md#sessions) for sessions and CSRF protection, and [hash](hash.md) for fast non-cryptographic hashes.
- [18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#constant-time-code) for writing constant-time code.

## Design rationale

- **One recommended choice per task.** Most security failures come from choosing or combining primitives, not from the primitives themselves. Offering one safe default per task (argon2id, XChaCha20-Poly1305, HMAC-SHA-256, Ed25519) makes the short code the safe code.
- **Secrets have their own types.** `SecretKey`, `PasswordHash` and `TotpSecret` are redacted when shown, and `ct.Choice` can't be used in an `if` without `reveal()`, so leaks through logs and timing are visible in the code.
- **Each group is a module of its own.** `hmac.sign` and `token.url_safe` say what they are for where they are called, and a program contains only what it imports.
- **Written in Tsootr.** The algorithms are ordinary code, checked like the rest of the program; only a handful of processor instructions come from [crypto-raw](crypto-raw.md).
- **Key exchange isn't offered.** X25519 gives two sides a common secret, but doesn't say who the other side is. [TLS](tls.md) combines it with certificates, so the library uses it only there.
- **The key decides the algorithm.** If a token could choose it, somebody could sign with a public key as if it were a shared one.
- **`totp.verify` returns the step, not a `Bool`,** and `last_used` has no default. So nobody forgets by accident that a code must work only once.
