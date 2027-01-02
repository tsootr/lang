# Change log

What changed in the language, the standard library and the compiler, for each [version](docs/rules/README.md#versions). The newest one is at the top.

## Next version

### Broken

- Other programs have a module of their own, [std/process](docs/std/process.md). `Command`, `Output`, `Child`, `ChildInput`, `ChildHandle`, `Streams`, `ProcessError` and the capability `Programs` are there, and not in `std/os` any more ([R1004](docs/rules/R1004.md)). To change a program, import them from `std/process`.
- An implementation of `ChildHandle` also needs `try_wait` and `signal`, and one of `FileHandle` needs `seek` and `set_len`. One of `Env` needs `hostname`, and one of `Process` needs `pid` and `cpus`.
- `{t:?}` writes a `Time` as `2026-03-01T09:00:00Z`, and not with the fields of the struct. Snapshots that contain one change.
- `Hasher.fixed()` gives other results than before, because a `Hasher` computes SipHash-1-3 now. From this version on, they stay the same.
- `std/http` is [std/net/http](docs/std/http.md) now, and [std/net](docs/std/net.md) is divided into modules. Nothing but the imports changes, and the error for an old name says the new one:

  | Before | Now |
  |---|---|
  | `import std/http;` | `import std/net/http;` |
  | `import std/http.{Router, Server};` | `import std/net/http.{Router, Server};` |
  | `TcpListener`, `TcpStream`, `TcpWriter` of `std/net` | `std/net/tcp` |
  | `UdpSocket` of `std/net` | `std/net/udp` |
  | `IpAddr`, `IpNet`, `SocketAddr`, `AddrParseError` of `std/net` | `std/net/ip` |
  | `net.lookup(host)` | `dns.lookup(host)` of `std/net/dns` |
- In an implementation of `Net`, `listen`, `connect` and `bind_udp` return a `ListenerHandle`, a `StreamHandle` and a `UdpHandle`, and so does `ListenerHandle.accept`. `TcpListener.over` and the others aren't needed there any more.
- `http.Error` has one more case, `Tls`, for servers whose certificate isn't good. A `match` that lists every case needs it, too.

### Security

- `Map` and `Set` hash their keys with a random key that is new for each run ([std/hash](docs/std/hash.md#hasher-and-the-hash-trait)). Before, somebody who chose the keys, such as a client of a web service, could make a map very slow. A lookup takes longer now: about 25 ns with a number as the key.

### Standard library

- <code>shell"…"</code> of [std/process](docs/std/process.md) writes a `Command` as in a shell, without one: it is split into arguments during compilation, and a value is never split.
- `Child.try_wait` asks whether a program has ended, and `Child.signal` sends it a signal.
- Files have a position: the trait `Seek` of [std/io](docs/std/io.md#seek), and `File.set_len`.
- [std/fs](docs/std/fs.md) has symbolic links (`create_link`, `read_link`, `link_metadata`, `canonicalize`), patterns (`glob`) and temporary directories (`temp_dir`). `MemFs` has them too.
- [std/os](docs/std/os.md) tells the name of the computer (`hostname`), the number of the process (`pid`) and how many CPUs it may use (`cpus`). `FakeProcess` of [std/testing](docs/std/testing.md#fakes) stands in for `Process`: a test sends the signals.
- [std/time](docs/std/time.md) has dates (`Date`, `Month`, `Weekday`), time zones (`TimeZone`, with the data of the IANA), times of day in a zone (`DateTime`) and patterns for them. `Time` and `Duration` are read from a text and written as one, also by `Data`: `Time.parse`, `to_rfc3339`, `Duration.parse`. New are `Time.unix`, `unix_millis`, `date`, `in_zone` and `truncate`, and `Duration.from_secs_f`, `as_secs_f`, `ZERO` and `MAX`.
- [std/cli](docs/std/cli.md#completions) makes completion scripts for Bash, Zsh, fish and PowerShell: `cli.completions`. Options can have the types `Duration`, `Time` and `Date`.
- `Secret` of the new module [std/secret](docs/std/secret.md) is a text that is hidden wherever it is shown.
- [std/sync](docs/std/sync.md) has `RwLock`, `Semaphore`, `Once`, `Lazy`, `WorkQueue` and `broadcast`. The documents had `broadcast` in `channel`, and a function `spawn_blocking`: functions of C with `@blocking` do its work ([R2522](docs/rules/R2522.md)).
- [std/encoding](docs/std/encoding.md) has `base64`, `hex`, `base32`, `base58`, `base85` and `pem`, each in a module of its own. They read only what they would write.
- <code>url"…"</code> and `Url` of the new module [std/net/url](docs/std/url.md): a value in an address is always encoded, `Url.parse` accepts only the schemes that it is given, and a password is never shown. The documents had them in `std/encoding`.
- [std/net/dns](docs/std/dns.md) finds more than addresses: mail servers (`mx`), texts (`txt`), services (`srv`), aliases (`cname`) and the names of an address (`reverse`). `FakeNet.dns` gives a test such entries.
- [std/net/http](docs/std/http.md#https) speaks HTTPS. The client checks the certificate of every server, and `ClientBuilder.tls` changes how. `Server.bind` takes a `ServerConfig`, `redirect_from` sends clients without TLS to the right address, and `Request.is_secure` tells how a client is connected. A redirect from `https` to `http` isn't followed.
- The new module [std/net/tls](docs/std/tls.md) encrypts connections with TLS 1.3 and 1.2, as a client and as a server, also with certificates for clients: `TlsStream`. It also reads certificates and keys, and checks whether a certificate is good for a host: `Certificate`, `PrivateKey`, `ClientConfig` and `ServerConfig`. `TestAuthority` of `std/testing` signs certificates for tests.
- [std/hash](docs/std/hash.md) has `xxh3`, `xxh3_128`, `siphash`, `fnv1a`, `crc32` and `crc32c`, also for data that comes in parts, and `hash.of` for values.
- The integers have the rest of the methods of [std/math](docs/std/math.md#integers): `to_be_bytes`, `to_le_bytes` and back, `mul_wide`, `swap_bytes`, `reverse_bits`, `count_zeros`, `isqrt`, `ilog2`, `ilog10`, `next_power_of_two`, `unsigned_abs`, `wrapping_neg` and `wrapping_shl`. Counting bits is much faster.
- [std/math](docs/std/math.md) has `Decimal` for money and other exact numbers with a fraction, `BigInt` for whole numbers of any size, the rounding modes (`Rounding`, `Float.round_with`) and constants such as `math.PI`. JSON and TOML keep every digit of them.
- [std/crypto](docs/std/crypto.md) begins: `sha256`, `sha384`, `sha512` and `blake3`, `hmac` for messages of other services, `token` for session ids and API keys, `crypto.equal`, and operations whose time says nothing about a secret (`std/crypto/ct`). Nobody outside has reviewed this code yet.
- `aead` of [std/crypto](docs/std/crypto.md#encryption) encrypts data with XChaCha20-Poly1305 and shows every change to it. Its keys are a `SecretKey`, which is hidden wherever it is shown.
- `password` of [std/crypto](docs/std/crypto.md#passwords) hashes passwords with argon2id, and checks hashes that other programs made with it.
- `signature` of [std/crypto](docs/std/crypto.md#signatures) signs data with Ed25519, and everybody can check it with the public key. It reads and writes the key files of OpenSSL.
- `jwt` of [std/crypto](docs/std/crypto.md#json-web-tokens) signs and checks JSON Web Tokens: HS256, Ed25519 and ES256, and RS256 for checking. `totp` has the [one-time codes](docs/std/crypto.md#one-time-codes-totp) of authenticator apps.
- `oidc` of [std/crypto](docs/std/crypto.md#signing-in-with-an-identity-provider-openid-connect) lets people sign in with an account from elsewhere, such as Google or their company. `FakeProvider` of `std/testing` stands in for the provider in tests.
- `mul_wide` and the products of `UInt128` and `Int128` are faster, because the product of two words is one instruction now ([Z0018](docs/optimizations/Z0018.md)).
- The hashes of `std/crypto` are faster, because `rotate_left` and `rotate_right` are one instruction now ([Z0017](docs/optimizations/Z0017.md)). `crc32c` uses the instruction of the processor for it.
- `lang` puts a constant that is a number, such as `T.SIZE` of a trait, into the code instead of reading it from memory. Branches that depend on it go away during compilation.
- In release builds, more small functions become part of their callers, because variables that are in registers no longer count as memory ([Z0001](docs/optimizations/Z0001.md)). Chains of operations with vectors are several times as fast.
- Release builds leave out writes to variables in memory that nothing reads ([Z0004](docs/optimizations/Z0004.md)). `shuffle` of a vector with a literal list is more than twice as fast.
- No optimisation turns a calculation with bits into a branch ([R3154](docs/rules/R3154.md)).
- The new module [std/simd](docs/std/simd.md) computes with several numbers at once, with the instructions of the processor for vectors: `Simd`, `Mask`, and names such as `U8x16` and `F32x4`. Integers that overflow still panic.
- [`@multiversion(levels: ["x86-64-v3"])`](docs/rules/R3155.md) on a function gives it a second version for newer processors, with instructions for 256 bits. The program looks once which one the processor can run. All versions give the same results.
- `Simd` has `lookup`, `lookup32` and `lookup64`, which look up bytes in a table, and `permute`, `shuffle` and `reverse` for lanes in another order ([std/simd](docs/std/simd.md#table-lookup)). They and `count_ones` use instructions of `x86-64-v2` in a function with `@multiversion`.
- `widen_low`, `widen_high`, `narrow` and `narrow_saturating` of `Simd` change lanes to a type twice or half as wide, as image filters need ([std/simd](docs/std/simd.md#widening-and-narrowing)).
- `dot_pairs` and `dot_quads` of `Simd` multiply lanes and add the products in pairs or in fours, as filters and matrices need ([std/simd](docs/std/simd.md#sums-of-products)).
- `mul_high` of `Simd` gives the upper half of each product, and `average` the number in the middle of two lanes ([std/simd](docs/std/simd.md#arithmetic)).
- `interleave` and `deinterleave` of `Simd` put the lanes of two vectors in turns and separate them again. `load_deinterleave3`, `store_interleave3` and `append_interleave3` do it for the channels of pixels, and exist for two and four channels, too ([std/simd](docs/std/simd.md#interleaving-and-pixels)).
- `TSOOTR_CPU` also takes `x86-64-v2` and `x86-64-v3` ([R3157](docs/rules/R3157.md)). With an unknown value, a program that asks for the level ends with an error now, where it ignored the value before.
- `tsootr test --cpu=all` runs the tests once for each level that the processor has, and `--cpu=baseline` or another level runs them only there ([R3158](docs/rules/R3158.md)). With `--json`, each test has the new field `cpu`.
- `Uuid` of the new module [std/uuid](docs/std/uuid.md): versions 4, 5 and 7, also as `rand.uuid()` and in JSON and TOML.
- A number literal is a `Decimal` or a `BigInt` where one is wanted, with exactly the digits that are written ([R2104](docs/rules/R2104.md)).
- The lint `unnamed-literal-arg` leaves out all numbers at the start of a call, as in `Date.new(2026, 3, 1)` ([R0420](docs/rules/R0420.md)).
- The lint `unflushed-writer` reports a stream that nothing finishes or flushes ([R3153](docs/rules/R3153.md)).

### Corrected

- The compiler no longer ends with a stack overflow at a chain with more than about 800 parts, such as `1 + 1 + …`, at about 190 loops inside each other, or at a constant with about 400 values inside each other. All of this is allowed.
- A function needs less of the stack in a release build ([Z0001](docs/optimizations/Z0001.md)).
- Attributes in a block mean the same as others: `@{ timeout: 50ms }`, `@{ skip: "why" }` and `@{ derive: Debug }` did nothing.
- Each `volatile_read` of a struct happens, also in a release build ([R1950](docs/rules/R1950.md)). The optimiser could leave it out.
- A value that is given away is copied first if a closure in the same call, or an implementation of a `using` around it, still uses it.
- A method that returns an `Option` or a `Result` with a value of a trait type inside, at any depth, converts that value.
- A `comptime` value that contains lists, texts or other values with memory can be changed or given away where it is used.
- `return;` and `break;` are allowed where an `Option<()>` is expected ([R0265](docs/rules/R0265.md), [R0255](docs/rules/R0255.md)).
- `b += more` for two `Bytes` appends to `b`. It copied all of `b` each time.
- An error inside a `yield` names its exact place.
- The compiler no longer crashes at a program or a test that is only `loop {}`.
- The result of a method becomes a value in an `Option` also if a type implements the trait several times ([R0702](docs/rules/R0702.md)): `val o: Option<Int> = many.join(3)` was an error.
- A program is the same in whatever directory `tsootr` runs ([R2911](docs/rules/R2911.md)). Stack traces name the files as seen from the package or the workspace.
- `tsootr audit --system --std` works again. It ended with a panic.
- A derive can give system code if its own package may have it ([R1901](docs/rules/R1901.md)), and its `@system` blocks need their `Safety:` text too ([R1912](docs/rules/R1912.md)).
- A constant without a written type can't show a type that fewer places can see ([R1227](docs/rules/R1227.md)).

## 0.0.2

1 January 2027.

### Broken

- `variant` takes the place of `enum`, and what such a type has are its *cases*: each of them can have data of its own, so there is more to it than an enumeration ([L0026](docs/reference/L0026.md)). Nothing else is different.

  | Before | Now |
  |---|---|
  | `enum Shape { Dot, Circle(r: Int) }` | `variant Shape { Dot, Circle(r: Int) }` |
  | `Type.variants()`, `Variant`, `Field.variant`, `TypeKind.Enum` in derives | `Type.cases()`, `Case`, `Field.case`, `TypeKind.Variant` ([R1318](docs/rules/R1318.md)) |
  | `Gen.variant` of [std/testing](docs/std/testing.md), `TomlError.UnknownVariant` | `Gen.case`, `TomlError.UnknownCase` |

  `variant` is a reserved word now, and `enum` is a name like any other ([R2735](docs/rules/R2735.md)).
- `export` takes the place of `pub`, and mirrors `import`. A struct says once what other packages can do with its fields, so a field has no visibility of its own ([L0062](docs/reference/L0062.md)).

  | Before | Now |
  |---|---|
  | `pub fn`, `pub(pkg) fn` | `export fn`, `export(package) fn` |
  | `@open pub struct`, or `pub` on each field | `export struct`: other packages read and change the fields ([R0504](docs/rules/R0504.md)) |
  | `pub struct` with `pub` on some fields | `export readonly struct`: other packages only read them ([R3149](docs/rules/R3149.md)) |
  | `pub struct` with private fields | `export opaque struct`: other packages don't see them ([R3150](docs/rules/R3150.md)) |
  | `pub fn` in an `impl` | `fn`: a member is as visible as its type ([R1223](docs/rules/R1223.md)) |
  | `fn` in an `impl` | `helper fn`, if other packages see the type ([R3151](docs/rules/R3151.md)) |
  | `--contracts=pub`, the lint `pub-error-type`, `Field.is_pub` | `--contracts=export`, `export-error-type`, `Field.is_open` |

  **Be careful with a struct that had private fields:** a plain `export struct` opens them for every package. Inside a package, every module that sees a struct can now use its fields. An `export struct` with an `invariant` has to be `readonly` or `opaque` ([R1728](docs/rules/R1728.md)).
- The types that own and share a value have names that say what they do ([std/sync](docs/std/sync.md)). To change a program, replace the names; nothing else is different. Before 1.0.0, a name of the core can change in this way ([R3008](docs/rules/R3008.md)).

  | Before | Now |
  |---|---|
  | `Box` | `SinglePtr` |
  | `Rc` | `SharedPtr` |
  | `Arc` | `SyncSharedPtr` |
  | `Weak` | `WeakPtr` |
  | `Cell` | `CheckedPtr` |

### Added

- Tsootr can be installed on Linux: `curl -fsSL https://tsootr.org/install.sh | sh`. The compiler finds the standard library beside itself, so `TSOOTR_STD` is only for working on the library ([R2949](docs/rules/R2949.md)).
- The support for editors is in [editors](editors/README.md): new for Neovim, Sublime Text and Zed, and moved here from a repository of its own for Visual Studio Code. Neovim and Zed use a new grammar for tree-sitter.
- Each [rule](docs/rules/README.md), each [error](docs/errors/README.md), each part of the [reference](docs/reference/README.md) and each [optimisation](docs/optimizations/README.md) has a number and a page of its own, with its examples. The [conventions](docs/conventions.md) say what of a page is binding. `tsootr explain` prints them, as in `tsootr explain R0326`.
- The [layout of `tsootr fmt`](docs/rules/README.md#layout) has rules.
- `tsootr build --release` makes a [release build](docs/reference/L0114.md), which checks no [contract](docs/rules/README.md#contracts--checking) and warns about each `todo()` that the program can reach. An optimiser makes the program faster. So far, it keeps fewer variables in memory.
- The capability `Programs` of [std/os](docs/std/process.md) starts other programs, with `Command`. `Std` includes it, and so does a `main` without a clause.
- `fs.set_executable`, and `executable` in `Metadata`.
- The [standard library](std/README.md) and its [pages](docs/std/README.md) are in the repository `lang`.
- [std/toml](docs/std/toml.md) reads and writes TOML files.
- The lint `needless-try` reports a `try` before something that can't fail ([R0716](docs/rules/R0716.md)).
- The lint `needless-errdefer` reports an `errdefer` in code that can't fail ([R2023](docs/rules/R2023.md)).

### Corrected

- Reading through a `subscript` with `mut self` needs a value that can change ([R0362](docs/rules/R0362.md)). Before, `g[0]` could change a `val`, and free memory that was still in use. To change a program, declare the variable with `mut`, or write `self` and keep what changes in a `CheckedPtr`.
- When a field of a struct panics while it is destroyed, the other fields are still destroyed, also one that was moved on only some of the ways ([R2011](docs/rules/R2011.md)). The older compiler `bootstrap` forgets that one.
- A stack trace names a module by its last part, also in a folder: `inner.f`, and not `deep/inner.f`. A function in a function is written in the same way, and not as `{f at 50}` ([R1214](docs/rules/R1214.md)).
- An error about a variable that a closure captured marks the right place: the argument beside the closure, or the name in its capture list. It could mark a name inside the closure instead. For `fn[xs]`, the advice is `xs = xs.copy()`.
- The names of one pattern of a list stand for different elements, so `[mut a, mut b]` can be used together, also by two tasks ([R0374](docs/rules/R0374.md)). It was an error before.
- A part of an element that nothing uses, as in `xs[5].name;`, is still looked up. So a wrong position panics, and a list that was moved before is an error ([R0270](docs/rules/R0270.md)). It was left out before.
- A name with `mut` in an arm with a guard takes its part of the value only when the guard is true, so the next arm can use it ([R0335](docs/rules/R0335.md)). Such a program was an error before.
- With `T: Add + Sub`, the results of `a + b` and `a - b` have two different types ([R2308](docs/rules/R2308.md)). The older compiler `bootstrap` still mixes them.
- A variable that a `defer` uses can be moved and get a new value, as in `val old = a; a = b;`, when nothing in between can panic ([R2021](docs/rules/R2021.md)). It was an error before.
- A `mut` parameter that has no value at the end of the function is reported at the move that no new value follows ([R0327](docs/rules/R0327.md)). It was reported at the first move, also if a new value came after that one.
- A type or trait that another module hides is an error also when it is written with its module, as in `p: shapes.Hidden` ([R1222](docs/rules/R1222.md)). It was accepted before.
- A member of a workspace without a package is an error also when the workspace is a package itself ([R1250](docs/rules/R1250.md)).
- The arguments of a type are checked also where the type stands behind an alias, as in `type Many<T> = List<Shown<T>>`, and where an alias is one of them ([R2324](docs/rules/R2324.md)). Some wrong types were accepted before.
- Some wrong operators are errors: `+%`, `-%` and `*%` on numbers with a fraction, a variable `Float` times a `Duration`, and `n *= 2s` and `d /= 2s`, whose results don't fit the variable ([R2124](docs/rules/R2124.md), [R2129](docs/rules/R2129.md)). A literal that is too large for one of the small floats, such as `Float16`, is one, too ([R2105](docs/rules/R2105.md)).
- What isn't the name of a derive in `@derive(…)`, such as `List<Int>` or `5`, is an error ([R1326](docs/rules/R1326.md)). It was ignored before.
- A `comptime fn` with a `with` clause is an error ([R1303](docs/rules/R1303.md)). It was accepted before, but no capability was there.
- A name in the pattern of `expect_err` or `expect_match` can't be one that the test already has ([R0136](docs/rules/R0136.md)). It was accepted before, but nothing was compared with it.
- `test group ""` is an error, and so are two functions of a test group with the same name ([R2403](docs/rules/R2403.md), [R2404](docs/rules/R2404.md)). They were accepted before.
- A function without a body, or with `@extern`, in a test group is an error ([R2503](docs/rules/R2503.md), [R2505](docs/rules/R2505.md)). It was accepted before.
- An address in the bounds of a public function is an error, as in its parameters, and `@system impl Send` for only one length of a type is one, too ([R1913](docs/rules/R1913.md), [R1928](docs/rules/R1928.md)). `@{ system }` is accepted before a function with a `Safety:` text.
- An import with an empty list, `import ~/users.{};`, is an unused import ([R1216](docs/rules/R1216.md)).
- An import is unused also when its word is in the file only as the name of something else, such as a field or a variable ([R1216](docs/rules/R1216.md)). It was accepted before.
- A mistake in `tsootr.toml` is one error, and doesn't lead to others.
- A loop in the action of a `defer` works also when a panic runs the action, and the loop declares a value that is dropped.
- `../lib` can be a member of a workspace.
- `tsootr build` and `run` end with the code 2 if the package has no program to build.
- `tsootr fmt` keeps the code as it is when comments stand in unusual places. After a `/* … */` with several lines, it could write spaces into the middle of a line, and it could write `pub(pkg,)`.
- A type, a trait or another declaration inside a function is an error, except for a function ([R0464](docs/rules/R0464.md)). It was accepted before, but nothing could use it.
- A reserved word can be a name behind `?.` as well: `child?.spawn()`.
- `pub` before a declaration in a function is an error also behind an attribute ([R1249](docs/rules/R1249.md)).
- `tsootr fmt` writes no space in `child.spawn()` and `fn none()`, where the name is a reserved word.
- `tsootr fmt` ends a line before each `|` of a long pattern, as before other operators ([R3135](docs/rules/R3135.md)), and doesn't follow links to directories.
- `build`, `run` and `test` show what the [lints](docs/rules/README.md#the-tool--lints) found, like `check`.
- An operator whose left side leaves, as in `{ return; } == 1`, and a sum that begins with a block, as in `(if c { 1 } else { 2 }) + 3;`, are accepted.
- A use after a move is also found where the value is never needed, as in `[a.x, panic("b")]`.
- Some patterns that had no meaning are errors:
  - an alternative or a range that never matches, as in `1 | 1` and `5..1` ([R0225](docs/rules/R0225.md));
  - two `..` in a list, `Cash()` for a case without fields, and `Coin.Cash` for a value of another variant ([R0230](docs/rules/R0230.md));
  - a field that a pattern names twice, and a `..` before other fields ([R0231](docs/rules/R0231.md)).
- Two texts in a `match` that are written differently, such as `"a"` and `"\u{61}"`, are the same pattern.
- A `match` with a range for every value of a type, such as `0..=99` and `100..=255` for `UInt8`, needs no `_`.
- A `match` on a list, whose arms look at the start and at the end, could be accepted although a longer list had no arm.
- Some mistakes with errors are found, which were accepted before:
  - `try` on an `Option` in a function that doesn't return an `Option` ([R0706](docs/rules/R0706.md));
  - an error that leaves a default value ([R0716](docs/rules/R0716.md));
  - a type that stands twice in a `fails` ([R0707](docs/rules/R0707.md));
  - an alternative that never matches in an arm of a `catch` ([R0727](docs/rules/R0727.md));
  - `msg` on a whole variant ([R0747](docs/rules/R0747.md));
  - a change through `?.` of a value that is shared, as in `m?.add()` for an `Option<Rc<T>>` ([R2027](docs/rules/R2027.md)).
- An error whose `source` isn't its only field gets no `From` from it. Before, a program that used it was accepted and stopped. `source: 0` gives one, too ([R0741](docs/rules/R0741.md)).
- `err(e) => fail e` works where a `Result` has several errors and the function fails with all of them.
- An arm of `catch` can name an error with its module, as in `stats.EmptyInput`, and by another name from an import ([R0724](docs/rules/R0724.md)).
- `(-0.0).abs()` is `0.0`.
- Some capabilities and tasks that had no clear meaning are errors:
  - a capability with type parameters or associated types ([R1001](docs/rules/R1001.md));
  - the same capability twice in a `with` or a `using` ([R1006](docs/rules/R1006.md), [R1009](docs/rules/R1009.md));
  - a `with` on a function type ([R0457](docs/rules/R0457.md)), which was ignored;
  - a `Task` or a `Spawner` that is inside the type of a parameter, or becomes a trait type ([R0909](docs/rules/R0909.md)), and a `Task` from a function call that a task of an outer scope uses ([R0922](docs/rules/R0922.md)).
- `@derive(Error)` writes no `From` for a type that is the `source` of two cases ([R0741](docs/rules/R0741.md)). It took one of them before.
- `_ = spawn f();` is accepted, and so is a `race` whose tasks give the same type where a trait type is wanted.
- A `return` in a `parallel for` or a `timeout` doesn't leave the scope around it, so a `join` behind it still counts ([R0935](docs/rules/R0935.md)).
- A function inside a function can have bounds of its own and default values, and its attributes are checked. It is there from its declaration to the end of the block ([R0406](docs/rules/R0406.md)), and it doesn't see the type parameters and the `Self` around it ([R0407](docs/rules/R0407.md)): a program that used them was accepted, but didn't work.
- The default value of a contract's parameter is checked, and can be used ([R1707](docs/rules/R1707.md)).
- A contract without a condition, `contract a() { }`, is an error ([R1702](docs/rules/R1702.md)).
- Some mistakes in tests are errors:
  - a test without a name, `test "" { }` ([R2401](docs/rules/R2401.md));
  - something else than tests, functions and groups in a group, and an attribute on a group ([R2403](docs/rules/R2403.md), [R2436](docs/rules/R2436.md)), which were ignored;
  - a mistake in the signature of a function in a group;
  - `for some(x) in …` behind the name of a test ([R0238](docs/rules/R0238.md)), which stopped the test runner at a row that didn't match;
  - an `@integration` test with a capability that the program declares itself ([R1033](docs/rules/R1033.md)).
- Before `val x: T;` has its value, only an assignment of the whole value is accepted, not `x.n = 1` or `f(&x)` ([R0125](docs/rules/R0125.md)).
- Tasks can no longer change an implementation of a capability at the same time: a capability requires `Send`, and none of its methods has `mut self` ([R1049](docs/rules/R1049.md)).
- In `fn f() -> fn() -> () with Stdio`, the `with` belongs to `f` ([R0465](docs/rules/R0465.md)).
- A `catch` on something that never gives a value has the type of its handler, as in `timeout(1s) { loop { … } } catch { TimedOut => 1 }` ([R0763](docs/rules/R0763.md)).
- When a task takes a variable, an error about it marks the use that takes it, and not an earlier one in the task that only reads. For a `timeout`, it marks the variable and not the time.
- A chain of iterators in a `scope` with a task that can fail borrows its variables only until it is used up ([R0451](docs/rules/R0451.md)). They couldn't be changed after the scope before.
- A `race` whose value nothing uses can have tasks of any type, as in `race { spawn { 1 }; };` ([R0954](docs/rules/R0954.md)). They had to give `()` before.
- A `for` takes a range of numbers that is stored in a variable, as it takes every other iterator ([R0278](docs/rules/R0278.md)). To use the range again, write `for n in r.copy()`. It was only read before, although a range of characters was taken.
- `spawn f(xs[0])` with an element that can't be moved is one error. A second one said that `xs` was moved.

## 0.0.1

28 December 2026.

The first version. The [core](docs/rules/README.md#versions--the-core) is frozen from here on. The [grammar](https://github.com/tsootr/reference/blob/main/grammar.md#changes-since-version-0) lists the changes of the syntax that came before.
