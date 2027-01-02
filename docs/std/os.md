# The operating system: `std/os`

Environment variables, command-line arguments, randomness, signals and exiting. Each area goes through a capability (`Env`, `Process`, `Rand`), so tests replace them. To start other programs, see [process](process.md).

```tsootr
import std/os;
import std/os.{Signal, exit};
```

The lowercase names `env` and `rand` are prelude aliases for free functions over the `Env` and `Rand` capabilities ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities)).

```tsootr
import std/testing.{MapEnv};

fn database_url() -> Str with Env => env.var("DATABASE_URL") ?? "postgres://localhost/dev";

println(database_url());                            // examples run with an empty environment
using Env = MapEnv.new(vars: ["DATABASE_URL": "postgres://db/prod"], args: []) {
    println(database_url());
}
// Output:
// postgres://localhost/dev
// postgres://db/prod
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

## Environment: `env` (capability `Env`)

| Signature | Description |
|---|---|
| `env.var(name: Str) -> Option<Str> with Env` | `none` if unset |
| `env.vars() -> Map<Str, Str> with Env` | every variable, in the order the process received them |
| `env.args() -> List<Str> with Env` | command-line arguments, without the program name (`main(args: List<Str>)` receives the same list) |
| `env.program() -> Str with Env` | the program name as invoked; under `tsootr run`, the path of the program that it built |
| `env.cwd() -> Path with Env` | the directory the process was started in |
| `env.home() -> Option<Path> with Env` | the user's home directory, if there is one |
| `os.hostname() -> Str with Env` | the name of the computer in its network |

Arguments and the directory are given as text: bytes that aren't UTF-8 become `\u{fffd}`. A variable whose name or value isn't UTF-8 is left out.

Setting environment variables at run time is not supported: they are shared by every task, and changing them would be hidden global state. Pass configuration explicitly, or use [config](config.md).

## Randomness: `rand` (capability `Rand`)

The real implementation uses the operating system's cryptographically secure generator; tests use `SeededRand.new(seed)` for repeatable results. `Rand` has one method, `fn bytes(self, n: Int) -> Bytes`, and the functions below are made from it.

| Signature | Description |
|---|---|
| `rand.int(r: Range<Int>) -> Int with Rand` | uniform in `r`: `rand.int(1..=6)`; panics when `r` is empty |
| `rand.float() -> Float with Rand` | in `0.0..1.0` |
| `rand.bool(p: Float = 0.5) -> Bool with Rand` | `true` with probability `p` |
| `rand.bytes(n: Int) -> Bytes with Rand` | `n` random bytes |
| `rand.pick(xs: List<T>) -> Option<T> with Rand` | a copy of one item, chosen uniformly; `none` for an empty list. `T: Copy` |
| `rand.shuffle(mut xs: List<T>) -> () with Rand` | puts the items in a random order, each order equally likely |
| `rand.uuid() -> Uuid with Rand` | version 4, the same as `Uuid.v4()` ([uuid](uuid.md)); for tokens, see [crypto](crypto.md) |

## Signals

| Signature | Description |
|---|---|
| `os.next_signal(kinds: List<Signal>) -> Signal with Process` | waits for the next of the listed signals |
| `variant Signal { Interrupt, Terminate, Hangup, User1, User2 }` | the signals a program can listen for: Ctrl-C, a request to stop, a lost terminal (often used for "reload"), two left to the program |

```tsootr no_run
import std/os.{Signal};

fn main() -> () {
    loop {
        match os.next_signal([.Hangup, .Terminate]) {
            .Hangup => println("reads the configuration again"),
            _ => break,
        }
    }
}
```

1. Without these functions, each of the signals ends the program. The first call that lists a signal changes this for the rest of the run.
2. A signal that arrives while no task waits for it is kept for the next call. Several signals of the same kind that arrive before that count as one.
3. When several tasks wait for the same signal, one of them gets it.
4. `os.next_signal` panics when the list is empty.
5. The interpreter doesn't hear signals. They end `tsootr run` at once, also when a task waits for them.

To wait for a signal and for something else at once, a task passes the signals on to a channel, and `select` does the rest:

```tsootr no_run
import std/os;
import std/os.{Signal};

fn main() -> () {
    val (tx, signals) = channel<Signal>(capacity: 1);
    scope {
        val listener = spawn {
            loop { tx.send(os.next_signal([.Hangup, .Terminate])) catch { _ => break }; }
        };
        loop {
            select {
                s = signals.recv() => match s {
                    some(.Hangup) => println("reads the configuration again"),
                    _ => break,
                },
                after(30s) => println("looks for work"),
            }
        }
        listener.cancel();                          // otherwise the scope waits for it
    }
}
```

The HTTP server already handles `Interrupt` and `Terminate` (graceful shutdown); listen for signals yourself only for custom behaviour, such as reloading configuration on `Hangup`.

## This process

| Signature | Description |
|---|---|
| `exit(code: Int) -> Never with Process` | ends the process **without** unwinding: `defer` and `Drop` don't run; prefer returning from `main`. Systems keep the lowest 8 bits of `code` |
| `os.pid() -> Int with Process` | the number of the process, as `kill` and a PID file use it |
| `os.cpus() -> Int with Process` | how many logical CPUs the process may use, at least 1: a limit set with `taskset` or for a container's CPU set counts, a limit of its CPU time doesn't |

`main` returning normally exits with code 0, a failure from `main` with code 1, and a panic with code 101 ([runtime](../rules/README.md#runtime--the-end-of-a-program)).

## Testing

| Capability | Fake |
|---|---|
| `Env` | `MapEnv.new(vars: ["PORT": "9000"], args: ["--verbose"], hostname: "web-1")` |
| `Process` | `FakeProcess.new(pid: 1, cpus: 1)`, `fn send(self, s: Signal) -> ()` |
| `Rand` | `SeededRand.new(42)` |

```tsootr
import std/testing.{SeededRand};

test "shuffling keeps every item" {
    using Rand = SeededRand.new(42) {
        mut deck = [1, 2, 3, 4, 5];
        rand.shuffle(&deck);
        expect_eq(deck.sorted(), [1, 2, 3, 4, 5]);
        expect(rand.int(1..=6) in 1..=6);
    }
}
```

A `FakeProcess` keeps the signals that a test sends until the program asks for them. Its `exit` ends the test with a panic that names the code. A copy is the same process.

```tsootr
import std/os;
import std/testing.{FakeProcess};

fn reloads() -> Int with Process {
    mut n = 0;
    while os.next_signal([.Hangup, .Terminate]) == .Hangup { n += 1; }
    n
}

test "a hangup reads the configuration again" {
    val process = FakeProcess.new();
    using Process = process {
        process.send(.Hangup);
        process.send(.Terminate);
        expect_eq(reloads(), 1);
    }
}
```

## See also

- [config](config.md) for typed configuration from the environment and files.
- [process](process.md) for starting other programs.
- [cli](cli.md) for parsing command-line arguments.
- [testing](testing.md#fakes) for `MapEnv` and `SeededRand`.
- [crypto](crypto.md) for tokens and keys.

## Design rationale

- **Read-only environment.** Environment variables are shared by every task; changing them at run time would be hidden global state, so configuration is passed explicitly.
- **No channel of signals.** Some task has to fill a channel, and every task belongs to a scope that waits for its end. So the program starts that task itself, and sees where it ends.
- **The name of the computer is part of `Env`.** It is different on each computer, as a variable is, so a test chooses it.
- **`exit` is a last resort.** It skips `defer` and `Drop`, so files may stay unflushed; returning from `main` runs them and gives the same exit codes.
- **Secure randomness by default.** The real `Rand` uses the operating system's secure generator, so a value meant to be unpredictable is never generated by a weak one by mistake; tests pick a seed instead.
