# Testing support: `std/testing`

The assertion functions, the fake implementations of every standard capability, generators for property tests, snapshot helpers and throwaway databases. The assertion functions are available in every `test`, `fuzz` and `bench` body without `import`; the rest comes from `std/testing`:

```tsootr
import std/testing;
import std/testing/gen;
import std/testing.{FakeClock, FakeNet, MemFs, MapEnv, SeededRand, CaptureLog, CaptureStdio, FakePrograms, Arbitrary, Gen};
```

```tsootr
import std/math.{Decimal};

fn split_bill(total: Decimal, people: Int) -> List<Decimal> => total.allocate(people);

test "a bill is split into shares that add up" {
    val shares = split_bill(100.00, 3);
    expect_eq(shares, [33.34, 33.33, 33.33]);
    expect_eq(shares.iter().sum(), 100.00);
}

test "no share is ever lost" for (cents: Int) in gen.range(0..1_000_000) {
    val total = Decimal.from(cents).div(100, scale: 2);
    for n in 1..20 {
        expect_eq(split_bill(total, n).iter().sum(), total);
    }
}

test "the clock is fake" {
    val clock = FakeClock.at("2026-03-01T00:00:00Z");
    using Clock = clock {
        clock.advance(90m);
        expect_eq(Time.now().to_rfc3339(), "2026-03-01T01:30:00Z");
    }
}
```

`tsootr test` runs these blocks; the second is checked on many generated cases, and a failing one is shrunk to the smallest input that still fails.

Guide, with test blocks, table tests, deterministic scheduling and the command line: [11 — Testing](https://github.com/tsootr/book/blob/main/11-testing.md).

## Assertions

| Signature | Description |
|---|---|
| `expect(cond: Bool) -> ()` | on failure, shows the values inside `cond`; the test continues |
| `require(cond: Bool) -> ()` | same, but stops the test |
| `expect_eq<T: Eq + Debug>(actual: T, expected: T) -> ()` | structural diff of structs, lists, maps and multi-line strings |
| `expect_ne<T: Eq + Debug>(actual: T, unexpected: T) -> ()` | the two values must differ |
| `expect_ok(call) -> T` | the success value of a failing call, or fails the test with the error and its context chain |
| `expect_err(call, pattern) -> ()` | the call must fail with an error matching `pattern`: `expect_err(parse("x"), .Empty)` |
| `expect_some<T>(opt: Option<T>) -> T` | the value, or fails the test |
| `expect_none<T: Debug>(opt: Option<T>) -> ()` | the option must be `none`; shows the value otherwise |
| `expect_match(value, pattern) -> ()` | `expect_match(res, ok(User { name: "Ada", .. }))` |
| `expect_image_eq(actual: Image, expected: Image, tolerance: Float = 0.0) -> ()` | same size, and at most `tolerance` (0.0–1.0) of pixel difference; reports where they differ ([image](image.md#testing)) |
| `expect_approx(a: Float, b: Float, tol: Float = 1e-9) -> ()` | the floats must agree within the relative tolerance `tol` ([math](math.md#comparing-and-checking)) |
| `expect_panics(f: fn() -> () fails E, msg: Str = "") -> () fails E` | `f` must panic with a message containing `msg` |
| `expect_snapshot<T: Debug>(value: T) -> ()` | compares with `__snapshots__/<test name>.snap`; `tsootr test --update-snapshots` accepts changes |
| `expect_contains(haystack, needle) -> ()` | for `Str`, `List`, `Map`, `Set` |
| `expect_equivalent<Trait, Ids>(left, right, calls: Int = 20, cases: Int = 100) -> ()` | two implementations of a trait answer random sequences of calls in the same way ([below](#comparing-two-implementations)) |

A failing call passed directly to `expect_ok`, `expect_err`, `expect_eq`, `expect_ne` or `expect_match` doesn't need `try`: it is captured as a `Result` ([11](https://github.com/tsootr/book/blob/main/11-testing.md#assertions)). The exact rules are in the [reference](../rules/README.md#tests--assertions).

## Fakes

Each standard capability has a fake. Provide them with `using`; a test that reaches a capability nobody provided doesn't compile ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md)).

| Fake | Implements | Main methods |
|---|---|---|
| `FakeClock` | `Clock` | `FakeClock.at(rfc3339: Str)`, `FakeClock.epoch()`, `fn advance(self, d: Duration) -> ()`, `fn set(self, t: Time) -> ()`; `sleep` returns once the clock reaches the deadline, instantly when every task is waiting ([below](#fake-time)). A copy is the same clock |
| `FakeNet` | `Net` | `respond(route, responses)`, `serve(addr, handler)`, `fail(host, error)`, `requests()` ([net](net.md#testing)) |
| `MemFs` | `Fs` | `MemFs.new()`, `MemFs.with_files<T: FileData>(files: Map<Str, T>)`, with every file as a `Str` or every file as `Bytes`, `fn read_only(own self) -> MemFs`, `fn files(self) -> Map<Path, Bytes>`; a copy is the same file system |
| `MapEnv` | `Env` | `MapEnv.new(vars: Map<Str, Str> = [:], args: List<Str> = [], hostname: Str = "localhost")` |
| `FakeProcess` | `Process` | `FakeProcess.new(pid: Int = 1, cpus: Int = 1)`, `fn send(self, s: Signal) -> ()` ([os](os.md#testing)) |
| `SeededRand` | `Rand` | `SeededRand.new(seed: Int)`: the same sequence on every run. A copy goes on with the same sequence |
| `CaptureLog` (*planned*) | `Log`, `Sink` | `records()`, `contains(level, text)`; also usable as a sink of a real `Logger` ([log](log.md#testing)) |
| `CaptureStdio` | `Stdio` | `CaptureStdio.new(stdin: Str = "", terminal: Option<TermSize> = none, colors: ColorSupport = .None)`, `fn keys(own self, k: List<Str>) -> CaptureStdio` (arrow keys and Space for prompts), `fn stdout(self) -> Str`, `fn stderr(self) -> Str`. With `terminal:` set, the program sees a terminal of that size ([term](term.md#testing)); for full-screen apps use `tui.test` ([tui](tui.md#testing)) |
| `FakePrograms` | `Programs` | `on(program, fn(List<Str>) -> Output)`, `fn commands(self) -> List<List<Str>>` ([process](process.md#testing)) |
| `CpuGpu` | `Gpu` | `CpuGpu.new(subgroup: 32)`: runs kernels on the CPU with bounds, race and barrier checks ([gpu](gpu.md#implementations)) |
| `CaptureMetrics` | `Metrics` | `counter(name, labels)`, `observations(name, labels)` ([metrics](metrics.md#testing)) |

`TestAuthority` makes certificates for the tests of encrypted connections ([tls](tls.md#testing)). `FakeProvider` is an identity provider in memory, for the tests of sign-ins ([crypto](crypto.md#testing-sign-ins)).

Your own capability traits get a generated fake with `@derive(Fake)`: `FakeX.new()`, an `on_<method>(fn(…) => …)` setter per method, and a `calls.<method>` list recording every call ([11](https://github.com/tsootr/book/blob/main/11-testing.md#fakes-through-capabilities)).

### Fake time

1. A `FakeClock` stands still while a task can run. When every task waits, it goes on at once to the moment that the next one waits for: the end of a `sleep`, of a `timeout`, or of `after` in a `select`. With several fake clocks, the one whose next moment is nearest goes on, and the others stand still.
2. `advance(d)` moves it forward and wakes the tasks whose time has come. They run when the current task waits. A negative `d` is a panic.
3. `set(t)` moves it forward in the same way. When `t` is in the past, only `Time.now()` changes, as when the clock of a computer is corrected: `Instant` and the tasks that sleep see nothing of it.
4. A task that waits for the network keeps the clock from going on for a moment (20 ms), so that an answer can arrive. `FakeNet` needs no such moment.
5. `FakeClock.at` takes a time in the format of RFC 3339, such as `"2026-03-01T09:30:00Z"` or `"2026-03-01T10:30:00.5+01:00"`, and panics on another text.

```tsootr
import std/testing.{FakeClock};

val clock = FakeClock.at("2026-03-01T09:30:00Z");
using Clock = clock.copy() {
    val start = Instant.now();
    scope {
        spawn { sleep(2h); println("second, after {start.elapsed()}"); };
        spawn { sleep(1h); println("first, after {start.elapsed()}"); };
    }
    clock.advance(30m);
    println(start.elapsed());
}
// Output:
// first, after 1h
// second, after 2h
// 2h30m
```

## Throwaway services

| Signature | Description |
|---|---|
| `testing.postgres() -> Db fails TestingError with Net, Env` | starts a PostgreSQL container (or reuses one started by `tsootr test`), creates a fresh database, and drops it when the `Db` is dropped |
| `testing.postgres(migrations: Path) -> Db fails TestingError with Net, Env, Fs` | also applies the migrations |
| `testing.mysql() -> Db fails TestingError with Net, Env`, `testing.mariadb() -> Db fails TestingError with Net, Env` | the same with a MySQL or MariaDB server; both also accept `migrations: Path` |
| `testing.redis() -> Redis fails TestingError with Net, Env` | starts a Redis-compatible server in a container (or reuses one), with a fresh logical database, flushed when the `Redis` is dropped ([redis](redis.md#testing)) |
| `testing.temp_dir() -> TempDir fails FsError with Fs` | a real temporary directory, deleted at the end |
| `testing.free_port() -> Int with Net` | an unused local port |

To use a server that is already running instead of a container, set its URL in `TSOOTR_TEST_POSTGRES_URL`, `TSOOTR_TEST_MYSQL_URL`, `TSOOTR_TEST_MARIADB_URL` or `TSOOTR_TEST_REDIS_URL`.

These are meant for `@integration` tests, which `tsootr test` runs only with `--integration`.

## Property-test generators

`for (x: T) in any` uses the `Arbitrary` implementation of `T`. The types of the prelude have one, and `@derive(Arbitrary)` gives one to a struct or a variant whose parts have it. Generated floats are always finite. The rules of these tests are in the [reference](../rules/README.md#tests--property-tests).

A `Gen<T>` makes values of the type `T`. The module `std/testing/gen` has the usual ones:

| Signature | Description |
|---|---|
| `gen.range(r: Range<Int>) -> Gen<Int>` | `for (n: Int) in gen.range(1..100)` |
| `gen.float(r: Range<Float>) -> Gen<Float>` | floats in `r`, including both ends |
| `gen.str(len: Range<Int>, chars: Str = "") -> Gen<Str>` | texts with a number of characters in `len`: from `chars` if given, otherwise any Unicode |
| `gen.ascii(len: Range<Int>) -> Gen<Str>` | printable ASCII strings with a length in `len` |
| `gen.one_of(own xs: List<T>) -> Gen<T>` | one of the given values, which are `Copy` and `Send` |
| `gen.list(own g: Gen<T>, len: Range<Int>) -> Gen<List<T>>` | lists of values from `g`, with a length in `len` |
| `gen.option(own g: Gen<T>) -> Gen<Option<T>>` | `none` or a value from `g` |

`Gen<T>` has these functions:

| Signature | Description |
|---|---|
| `fn map<U>(own self, own f: fn(T) -> U) -> Gen<U>` | gives `f(x)` for each value `x` |
| `fn filter(own self, own f: fn(T) -> Bool) -> Gen<T>` | only the values for which `f` holds. It panics when 100 values in a row don't; a `where` clause on the test is often simpler |
| `fn samples(self, n: Int, seed: Int = 0) -> List<T>` | `n` values, to see what a generator gives |
| `Gen.new(own make: fn(mut Source) -> T) -> Gen<T>` | a generator that builds each value with `make` |

The `Source` given to `make` has the choices:

| Signature | Description |
|---|---|
| `fn any<T: Arbitrary>(mut self) -> T` | any value of `T` |
| `fn draw<T>(mut self, g: Gen<T>) -> T` | a value of `g` |
| `fn one_of(mut self, n: Int) -> Int` | a number from 0 to `n - 1`, all equally often |
| `fn case(mut self, simplest: Int, all: Int) -> Int` | the number of a case to build, from 0 to `all - 1`; deep inside other values one of the first `simplest`, so that a value that holds others of its type ends |
| `fn up_to(mut self, max: Int) -> Int` | a number from 0 to `max`; 0, `max` and small numbers come more often |

```tsootr
import std/testing.{Arbitrary, Gen};
import std/testing/gen;

@derive(Eq, Debug)
struct Email(Str);

impl Arbitrary for Email {
    fn arbitrary() -> Gen<Email> =>
        gen.str(1..20, chars: "abcxyz019._").map(fn(user) => Email("{user}@example.com"));
}

test "every generated email has one @" for (e: Email) in any {
    expect_eq(e.0.count("@"), 1);
}
```

When the parts of a value depend on each other, `Gen.new` builds them together:

```tsootr
import std/testing.{Arbitrary, Gen};
import std/testing/gen;

@derive(Debug)
struct Span { low: Int, high: Int }

impl Arbitrary for Span {
    fn arbitrary() -> Gen<Span> => Gen.new(fn(mut s) {
        val low = s.draw(gen.range(0..1000));
        Span { low, high: low + s.up_to(50) }
    });
}

test "a span isn't negative" for (s: Span) in any {
    expect(s.low <= s.high)
}
```

An input that fails is made smaller by making simpler choices: the generator runs again, and each of its numbers is lowered, or left out with the list item it belongs to. So a type or a generator needs no code for it, and a smaller input is always one that the generator can give. A choice of 0 should therefore stand for the simplest case, as in `match s.one_of(2) { 0 => .Leaf(s.any()), _ => .Node(s.any()) }`.

## Comparing two implementations

`expect_equivalent<Trait, Ids>(left, right)` checks that two implementations of a trait can replace each other, typically a fake and the production implementation. Guide: [11](https://github.com/tsootr/book/blob/main/11-testing.md#two-implementations-of-a-trait-expect_equivalent).

| Argument | Meaning |
|---|---|
| `Trait` | the trait whose methods are called |
| `Ids` | the id types that each side generates itself: one type, or a tuple such as `(OrderId, UserId)`. Leave it out if there are none |
| `left`, `right` | functions without parameters that create each implementation. They are called again for every sequence, so each one starts from an empty state; they may fail, which fails the test |
| `calls` | the most calls in one sequence |
| `cases` | the number of sequences. Lower it when creating an implementation is slow, such as a new database each time |

- **Arguments** are generated with `Arbitrary`, and calls that break a `requires` clause of the trait are skipped. A method that has a parameter type without `Arbitrary` can't be called: the test doesn't compile, and the error names the method.
- **Results** are compared with `Eq`, and errors by their `code()`, because the details of an error (a driver's message, for example) may differ.
- **Ids** of the types in `Ids` are paired in the order they first appear. A later call that takes such an id passes each side the id it returned itself. Some calls use an id that neither side has returned, to compare how a missing record is handled.
- **Order matters** in a `List`. If the order of a query isn't part of the trait's promise, return a `Set`, or sort in both implementations.
- **Time**: values that depend on the current time are equal only if both sides read it from `Clock` ([time](time.md)), not from the database's own clock.

Like every property test, it is shrunk and can be replayed with `--seed`. A test that passes has found no difference in the sequences it tried; it doesn't prove that there is none.

## Benchmarks

Inside a `bench` block, `measure { … }` marks the measured part. `black_box(x)` stops the optimiser from removing a computation whose result is unused.

```tsootr
bench "splitting a large bill" {
    val total: Decimal = 1_000_000.00;
    measure {
        black_box(split_bill(total, 7));
    }
}
```

## Errors

```tsootr fragment
// declared in std/testing
@derive(Error, Debug)
variant TestingError {
    @{ msg: "no container runtime found (install Docker or Podman, or set {env})" }
    NoContainerRuntime(env: Str),

    @{ msg: "service {name} did not start: {reason}" }
    StartFailed(name: Str, reason: Str),
}
```

## See also

- [11](https://github.com/tsootr/book/blob/main/11-testing.md) for the guide.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md) for how fakes replace capabilities with `using`.
- [specs/doc-tests](https://github.com/tsootr/bootstrap/blob/main/docs/internals/specs/doc-tests.md) for how the examples of this documentation are tested.

## Design rationale

- **Fakes for every capability.** Every side effect goes through a capability, so every side effect has a fake: tests never touch the disk, the network or the real clock unless they ask for a throwaway service.
- **Assertions show values, not just failure.** `expect` shows each sub-expression of a failed condition, and `expect_eq` shows a structural diff, so a failure says what differed without rerunning under a debugger.
- **Property tests are ordinary tests.** `for … in any` turns a test into a property test with no separate framework; a failure is made small, and happens again on the next run.
- **Choices are made smaller, not values.** If each type had to say which of its values are smaller, a type with an invariant would need code to keep it. The generator already knows the rules of its values.
