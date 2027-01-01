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
| signed tokens for other services | `jwt.sign`, `jwt.verify` (*planned*) | short-lived, with an expiry; HS256 between your own services, Ed25519 or ES256 when others verify |
| two-factor codes from an authenticator app | `totp.new_secret`, `totp.verify` (*planned*) | 6 digits, 30 seconds |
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

*Planned.*

```tsootr fragment
import std/crypto/jwt;
import std/crypto/jwt.{JwtKey};

@derive(Data)
struct Claims { sub: Str, role: Str }

val signing_key = JwtKey.hs256(SecretKey.generate());
val t = jwt.sign(Claims { sub: "user-7", role: "admin" }, key: signing_key, ttl: 15m);
val claims = try jwt.verify<Claims>(t, key: signing_key);     // checks signature, expiry and algorithm
println(claims.role);
sleep(16m);                                                    // the clock of doc examples is fake
println(jwt.verify<Claims>(t, key: signing_key) catch { e => "{e}" }.starts_with("token expired"));
// Output:
// admin
// true
```

| Signature | Description |
|---|---|
| `jwt.sign<T: Data>(claims: T, key: JwtKey, ttl: Duration) -> Str with Clock` | adds `iat` and `exp` |
| `jwt.verify<T: Data>(token: Str, key: JwtKey) -> T fails JwtError with Clock` | only the key's algorithm is accepted |
| `JwtKey.hs256(secret: SecretKey) -> JwtKey`, `JwtKey.ed25519(…)`, `JwtKey.es256(…)`, `JwtKey.from_jwks(json: Str) -> List<JwtKey> fails JwtError` | a shared-secret key; public-key keys; the keys an identity provider publishes |

## One-time codes (TOTP)

*Planned.*

Time-based one-time passwords are the 6-digit codes that authenticator apps show for two-factor sign-in. The server and the app share a secret; each derives the code of the current 30-second window from it and the time.

```tsootr fragment
import std/crypto/totp;

// Enrolment: show the QR code, then confirm with a first code before enabling.
val secret = totp.new_secret();
val uri = totp.uri(secret, issuer: "Shop", account: "ada@example.com");
println(uri.starts_with("otpauth://totp/Shop:ada%40example.com?secret="));

// Sign-in: each code is accepted once.
val code = totp.code(secret);                      // what the app shows now
val step = totp.verify_step(secret, code);
println(step.is_some());
println(totp.verify(secret, code, last_used: step));
// Output:
// true
// true
// false
```

The secret is stored encrypted with `aead.encrypt` ([encryption](#encryption)), and the matched step with the user, so the same code can't be used twice.

| Signature | Description |
|---|---|
| `totp.new_secret() -> TotpSecret with Rand` | 160 random bits; redacted in `Show`/`Debug`. Store it encrypted ([encryption](#encryption)) |
| `TotpSecret.from_bytes(b: Bytes) -> TotpSecret fails CryptoError` | `fn to_bytes(self) -> Bytes`, `fn to_base32(self) -> Str` (for typing the secret in by hand) |
| `totp.uri(secret: TotpSecret, issuer: Str, account: Str) -> Str` | the `otpauth://` link that authenticator apps read from a QR code |
| `totp.code(secret: TotpSecret) -> Str with Clock` | the current code |
| `totp.verify(secret: TotpSecret, code: Str, last_used: Option<Int> = none, window: Int = 1) -> Bool with Clock` | constant time; accepts the codes of `window` steps before and after the current one, for clock drift |
| `totp.verify_step(secret: TotpSecret, code: Str, last_used: Option<Int> = none, window: Int = 1) -> Option<Int> with Clock` | the matched time step: store it as `last_used`, so each code works only once |

Rate-limit code checks ([http](http.md#middleware)): a 6-digit code can be guessed with enough attempts.

## Signing in with an identity provider (OpenID Connect)

*Planned.*

`oidc.Client` implements the browser sign-in flow of OpenID Connect, which identity providers (company directories, social accounts) offer: the user is sent to the provider, signs in there, and comes back with a code that the server exchanges for a verified identity. The client uses PKCE and checks `state` and `nonce`, so a stolen or replayed code can't be used.

```tsootr fragment
// in a web service: `cfg` and the `Auth` session type belong to the application
val google = try oidc.Client.discover("https://accounts.google.com",
    client_id: cfg.oidc_id, client_secret: cfg.oidc_secret,
    redirect: url"https://shop.example/auth/callback");

fn start(mut session: Session<Auth>) -> Response with Rand {
    val (url, pending) = google.authorize(scopes: ["openid", "email"]);
    session.data.pending = some(pending);           // state, nonce and PKCE verifier
    Response.redirect(url.to_str())
}

fn callback(req: Request, mut session: Session<Auth>) -> Response fails oidc.Error with Net, Clock {
    val pending = session.data.pending.take() ?? fail oidc.Error.NoPendingLogin;
    val id = try google.finish(req.uri(), pending);
    session.renew();
    session.data.subject = some(id.subject);
    Response.redirect("/")
}
```

| Signature | Description |
|---|---|
| `oidc.Client.discover(issuer: Str, client_id: Str, client_secret: Option<Str>, redirect: Url) -> Client fails oidc.Error with Net` | reads the provider's configuration and signing keys from `{issuer}/.well-known/openid-configuration`; keys are refreshed when they rotate |
| `fn authorize(self, scopes: List<Str>, extra: Map<Str, Str> = [:]) -> (Url, Pending) with Rand` | the URL to send the browser to, and the values to keep in the session until it comes back |
| `fn finish(self, callback: Uri, pending: Pending) -> Identity fails oidc.Error with Net, Clock` | checks `state`, exchanges the code, verifies the ID token's signature, issuer, audience, expiry and nonce |
| `fn refresh(self, refresh_token: Str) -> Tokens fails oidc.Error with Net` | new access token |

`Identity` has `subject: Str` (the provider's stable user id: use it, not the email, to find the user), `email: Option<Str>`, `email_verified: Bool`, `name: Option<Str>`, `claims: Json` (everything else) and `tokens: Tokens`. `Tokens` has `access: Str`, `refresh: Option<Str>` and `expires_at: Time`; tokens are redacted in `Show`/`Debug`. `Pending` is `Data`, so it can be stored in any session store.

For server-to-server calls with no user present, `oidc.client_credentials(token_url: Url, client_id: Str, client_secret: Str, scopes: List<Str>) -> Tokens fails oidc.Error with Net` gets an access token directly.

## Building blocks

*Planned.*

Everything in this module is written in Tsootr. The few processor instructions it needs (AES, carry-less multiplication for GCM, SHA) come from [crypto/raw](crypto-raw.md), which also serves packages that implement other algorithms.

## Errors

`CryptoError` has `DecryptFailed`, `InvalidKey` and `BadHash`. The rest is *planned*.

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
variant Error {                                   // oidc.Error
    @{ status: 400, msg: "no sign-in in progress for this session" }
    NoPendingLogin,

    @{ status: 400, msg: "the sign-in response does not match the request (state)" }
    StateMismatch,

    @{ status: 401, msg: "the identity provider refused the sign-in: {error}" }
    Denied(error: Str, description: Option<Str>),

    @{ status: 401, msg: "invalid ID token: {reason}" }
    InvalidToken(reason: Str),

    @{ status: 502, msg: "could not reach the identity provider: {cause}", source: cause }
    Provider(cause: http.Error),
}

@derive(Error, Problem, Debug)
variant JwtError {
    @{ status: 401, msg: "malformed token" }
    Malformed,

    @{ status: 401, msg: "invalid token signature" }
    BadSignature,

    @{ status: 401, msg: "token expired at {at}" }
    Expired(at: Time),

    @{ status: 401, msg: "token not valid before {at}" }
    NotYetValid(at: Time),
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

*Planned:* with `FakeClock`, token expiry and TOTP windows are tested without waiting:

```tsootr fragment
import std/testing.{FakeClock};
import std/crypto/jwt.{JwtKey};

test "tokens expire after their ttl" {
    val clock = FakeClock.at("2026-03-01T00:00:00Z");
    using Rand = SeededRand.new(7), Clock = clock {
        val key = JwtKey.hs256(SecretKey.generate());
        val t = jwt.sign(Claims { sub: "u1", role: "user" }, key: key, ttl: 15m);
        clock.advance(16m);
        expect_err(jwt.verify<Claims>(t, key: key), .Expired(..));
    }
}
```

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
- **Verification fixes the algorithm.** `jwt.verify` accepts only the algorithm of the key it is given, which closes a class of attacks where a token chooses its own algorithm.
