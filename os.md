# The operating system: `std/os`

Environment variables, command-line arguments, subprocesses, signals and exiting. Each area goes through a capability (`Env`, `Process`, `Rand`), so tests replace them.

```tsootr
import std/os;
import std/os.{Command, Signal, exit};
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
| `env.program() -> Str with Env` | the program name as invoked; under `tsootr run`, the name of the package |
| `env.cwd() -> Path with Env` | the directory the process was started in |
| `env.home() -> Option<Path> with Env` | the user's home directory, if there is one |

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
| `rand.uuid() -> Uuid with Rand` (*planned*) | version 4, the same as `Uuid.v4()` ([uuid](uuid.md)); for tokens, see [crypto](crypto.md) |

## Subprocesses: `Command` (capability `Process`)

Arguments are passed as a list, never through a shell, so user input can't inject extra commands. The `shell"…"` template builds the list from a string safely ([14](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#sql)). `Command` and `FakeProcess` aren't built yet (*planned*).

```tsootr
import std/testing.{FakeProcess};

fn current_commit(repo: Path) -> Str fails ProcessError with Process {
    val out = try Command.new("git").args(["log", "-1", "--format=%H"]).dir(repo).output();
    out.stdout_str().trim()
}

using Process = FakeProcess.new().on("git", fn(args) => Output.ok("abc123\n")) {
    println(try current_commit("/srv/app"));
}
// Output: abc123
```

Doc examples can't start real programs, so this one uses `FakeProcess`.

| Signature | Description |
|---|---|
| `Command.new(program: Str) -> Command` | a command that runs `program`, found on the `PATH` unless it contains a `/` |
| `fn arg(own self, a: Str) -> Command` / `fn args(own self, a: List<Str>) -> Command` | adds one argument; adds several |
| `fn env(own self, name: Str, value: Str) -> Command` / `fn clear_env(own self) -> Command` | the child's environment |
| `fn dir(own self, p: Path) -> Command` | working directory |
| `fn stdin(own self, data: Bytes) -> Command` | data given to the child's standard input |
| `fn output(own self) -> Output fails ProcessError with Process` | runs to completion; fails if the program can't start or exits with a non-zero code |
| `fn status(own self) -> Int fails ProcessError with Process` | runs, returns the exit code without failing on non-zero |
| `fn spawn(own self) -> Child fails ProcessError with Process` | runs in the background |

`Output` has `status: Int`, `stdout: Bytes`, `stderr: Bytes`, and `stdout_str()` / `stderr_str()`. A `Child` has `fn wait(mut self) -> Int fails ProcessError`, `fn kill(mut self) -> ()`, and `stdin` / `stdout` streams ([io](io.md)); dropping a running `Child` kills it.

## Signals

| Signature | Description |
|---|---|
| `os.next_signal(kinds: List<Signal>) -> Signal with Process` | waits for the next of the listed signals |
| `os.signals(kinds: List<Signal>) -> Receiver<Signal> with Process` | delivers the listed signals on a channel |
| `enum Signal { Interrupt, Terminate, Hangup, User1, User2 }` | the signals a program can listen for: Ctrl-C, a request to stop, a lost terminal (often used for "reload"), two left to the program |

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

The HTTP server already handles `Interrupt` and `Terminate` (graceful shutdown); listen for signals yourself only for custom behaviour, such as reloading configuration on `Hangup`.

## Exiting

| Signature | Description |
|---|---|
| `exit(code: Int) -> Never with Process` | ends the process **without** unwinding: `defer` and `Drop` don't run; prefer returning from `main`. Systems keep the lowest 8 bits of `code` |
| `os.pid() -> Int` | the process id |
| `os.hostname() -> Str` | the machine's name |
| `os.cpus() -> Int` | logical CPUs available to the process |

`main` returning normally exits with code 0, a failure from `main` with code 1, and a panic with code 101 ([runtime](https://github.com/tsootr/lang/blob/main/docs/rules/28-runtime.md#the-end-of-a-program)).

## Errors

```tsootr fragment
// declared in std/os
@derive(Error, Debug)
enum ProcessError {
    @{ msg: "program {program:?} not found" }
    NotFound(program: Str),

    @{ msg: "{program} exited with code {code}: {stderr}" }
    Failed(program: Str, code: Int, stderr: Str),

    @{ msg: "could not start {program}: {detail}" }
    Spawn(program: Str, detail: Str),
}
```

## Testing

| Capability | Fake |
|---|---|
| `Env` | `MapEnv.new(vars: ["PORT": "9000"], args: ["--verbose"])` |
| `Rand` | `SeededRand.new(42)` |
| `Process` | `FakeProcess.new().on("git", fn(args) => Output.ok("abc123\n"))`, which records every command run |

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

## See also

- [config](config.md) for typed configuration from the environment and files.
- [cli](cli.md) for parsing command-line arguments.
- [testing](testing.md#fakes) for `MapEnv`, `SeededRand` and `FakeProcess`.
- [crypto](crypto.md) for tokens and keys.

## Design rationale

- **No shell.** Building a command line as one string invites injection as soon as part of it comes from a user. Arguments are a list, and `shell"…"` splits a template safely when a string is more readable.
- **Read-only environment.** Environment variables are shared by every task; changing them at run time would be hidden global state, so configuration is passed explicitly.
- **`exit` is a last resort.** It skips `defer` and `Drop`, so files may stay unflushed; returning from `main` runs them and gives the same exit codes.
- **Secure randomness by default.** The real `Rand` uses the operating system's secure generator, so a value meant to be unpredictable is never generated by a weak one by mistake; tests pick a seed instead.
