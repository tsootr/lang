# The operating system: `std/os`

Environment variables, command-line arguments, other programs, signals and exiting. Each area goes through a capability (`Env`, `Process`, `Programs`, `Rand`), so tests replace them.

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

## Other programs: `Command` (capability `Programs`)

Arguments are passed as a list, never through a shell, so user input can't inject extra commands. `Programs` isn't in the prelude: import it from `std/os` to name it in a `with` clause.

```tsootr
import std/os.{Command, Output, ProcessError, Programs};
import std/testing.{FakePrograms};

fn current_commit(repo: Path) -> Str fails ProcessError with Programs {
    val out = try Command.new("git").args(["log", "-1", "--format=%H"]).dir(repo).output();
    out.stdout_str().trim()
}

using Programs = FakePrograms.new().on("git", fn(args) => Output.ok("abc123\n")) {
    println(try current_commit("/srv/app"));
}
// Output: abc123
```

Doc examples can't start real programs, so this one uses `FakePrograms`.

| Signature | Description |
|---|---|
| `Command.new(program: Str) -> Command` | a command that runs `program`, found on the `PATH` of this program unless it contains a `/` |
| `fn arg(own self, a: Str) -> Command` / `fn args(own self, a: List<Str>) -> Command` | adds one argument; adds several |
| `fn env(own self, name: Str, value: Str) -> Command` / `fn clear_env(own self) -> Command` | adds a variable to those of this program; starts without any |
| `fn dir(own self, p: Path) -> Command` | working directory. A `program` such as `./tool` is still searched from the directory of this program |
| `fn stdin(own self, data: Bytes) -> Command` | data given to its standard input |
| `fn output(own self) -> Output fails ProcessError with Programs` | runs to completion; fails if the program can't start or exits with a non-zero code. Without `stdin`, its input is empty |
| `fn status(own self) -> Int fails ProcessError with Programs` | runs, returns the exit code without failing on non-zero. It writes where this program does, and reads there too without `stdin` |
| `fn spawn(own self) -> Child fails ProcessError with Programs` | runs in the background |
| <code>shell"…"</code> (*planned*) | builds the list from a string safely |

`Output` has `status: Int`, `stdout: Bytes`, `stderr: Bytes`, and `stdout_str()` / `stderr_str()`. A program that a signal ended has the code 128 plus the number of the signal, as in a shell.

A `Child` is a program that runs:

| Signature | Description |
|---|---|
| `child.stdin: ChildInput` | implements `Write` ([io](io.md)); `close()` ends the input |
| `child.stdout: Reader` / `child.stderr: Reader` | what the program writes ([io](io.md)). Read both when it writes much: it waits while nobody does |
| `fn wait(mut self) -> Int` | closes its input, waits for its end and returns its code |
| `fn kill(mut self) -> ()` | ends it at once |

1. A `Child` that is dropped ends its program. So does a task that is cancelled or runs out of time in `output`, `status` or `wait`.
2. The capabilities of this program don't limit the ones that it starts. That is why `Programs` is a capability of its own.
3. A started program gets the three standard streams and no other open file. It handles signals as if it was started by the system.
4. This needs Linux 5.4 or newer.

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
    Failed(program: Str, code: Int, stdout: Str, stderr: Str),   // with everything that it wrote

    @{ msg: "could not start {program}: {detail}" }
    Spawn(program: Str, detail: Str),

    @{ msg: "could not read what {program} writes: {detail}" }
    Broken(program: Str, detail: Str),
}
```

## Testing

| Capability | Fake |
|---|---|
| `Env` | `MapEnv.new(vars: ["PORT": "9000"], args: ["--verbose"])` |
| `Rand` | `SeededRand.new(42)` |
| `Programs` | `FakePrograms.new().on("git", fn(args) => Output.ok("abc123\n"))`; `commands()` lists every command that was started. `Output.failed(2, "no such branch")` is a program that fails |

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
- [testing](testing.md#fakes) for `MapEnv`, `SeededRand` and `FakePrograms`.
- [crypto](crypto.md) for tokens and keys.

## Design rationale

- **No shell.** Building a command line as one string invites injection as soon as part of it comes from a user. Arguments are a list, and `shell"…"` splits a template safely when a string is more readable.
- **A capability for programs alone.** A started program can do everything that the user can. A web service needs `Process` to shut down cleanly, and shouldn't be able to start programs because of that.
- **Read-only environment.** Environment variables are shared by every task; changing them at run time would be hidden global state, so configuration is passed explicitly.
- **`exit` is a last resort.** It skips `defer` and `Drop`, so files may stay unflushed; returning from `main` runs them and gives the same exit codes.
- **Secure randomness by default.** The real `Rand` uses the operating system's secure generator, so a value meant to be unpredictable is never generated by a weak one by mistake; tests pick a seed instead.
