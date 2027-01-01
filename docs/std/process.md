# Other programs: `std/process`

Starting other programs, giving them input, reading what they write and ending them. Arguments are a list and never go through a shell, so user input can't inject extra commands.

```tsootr
import std/process.{Child, Command, Output, ProcessError, Programs, shell};
```

Starting a program needs the `Programs` capability. It isn't in the prelude: import it to name it in a `with` clause.

```tsootr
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

Doc examples can't start real programs, so they use `FakePrograms`.

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

This module is about *other* programs. The signals and the end of this one are in [os](os.md), with the capability `Process`.

## `Command`

A program, and how to start it. Each method gives the changed command back, so calls can be chained.

| Signature | Description |
|---|---|
| `Command.new(program: Str) -> Command` | a command that runs `program`, found on the `PATH` of this program unless it contains a `/` |
| `fn arg(own self, a: Str) -> Command` / `fn args(own self, a: List<Str>) -> Command` | adds one argument; adds several |
| `fn env(own self, name: Str, value: Str) -> Command` / `fn clear_env(own self) -> Command` | adds a variable to those of this program; starts without any |
| `fn dir(own self, p: Path) -> Command` | working directory. A `program` such as `./tool` is still searched from the directory of this program |
| `fn stdin(own self, data: Bytes) -> Command` | data given to its standard input |

Three methods start it:

| Signature | Description |
|---|---|
| `fn output(own self) -> Output fails ProcessError with Programs` | runs to completion; fails if the program can't start or exits with a non-zero code. Without `stdin`, its input is empty |
| `fn status(own self) -> Int fails ProcessError with Programs` | runs, returns the exit code without failing on non-zero. It writes where this program does, and reads there too without `stdin` |
| `fn spawn(own self) -> Child fails ProcessError with Programs` | runs in the background. Panics after `stdin`: write to the `stdin` of the `Child` instead |

1. The capabilities of this program don't limit the ones that it starts. That is why `Programs` is a capability of its own.
2. A started program gets the three standard streams and no other open file. It handles signals as if it was started by the system.
3. This needs Linux 5.4 or newer.

## <code>shell"…"</code>

A command written as in a shell, without a shell. The text is split into arguments while the program is compiled, and a value is never split:

```tsootr
val file = "my notes.txt; rm -rf /";
val more = ["--stat", "--color=never"];
val c = shell"git log {more} --format='%h %s' -- {file}";
println(c.program);
for a in c.arguments { println(a); }
// Output:
// git
// log
// --stat
// --color=never
// --format=%h %s
// --
// my notes.txt; rm -rf /
```

The result is a `Command`, so `dir`, `env`, `output` and the others follow as usual: `try shell"git fetch".dir(repo).output()`.

1. Spaces and new lines separate arguments. Text between `'` is taken as it is, except for its values, and belongs to one argument; `''` is an empty one.
2. A value is a part of the argument that it stands in, as its text: `--max={n}` is one argument for every `n`. An empty text that stands alone is an empty argument.
3. A `List<Str>` gives one argument for each item, and none when it is empty. It must stand alone: `x{list}` is a compile error.
4. The first word is the program. It can't contain a value, so that no input chooses what is started; use `Command.new` for that.
5. What only a shell understands is a compile error outside of `'`: ``| & ; < > ( ) $ ` \ " * ? [ ] { }``, a `~` or `#` at the start of an argument, and a variable before the program, such as `A=1 git`. To connect two programs, give the output of one to the `stdin` of the other.

```tsootr compile_fail E1308
val c = shell"ls | wc -l";   // ERROR: `|` needs a shell
```

**A value can still be an option.** A program reads `--force` as an option wherever it came from. Write `--` before values from outside, as above, if the program supports it.

## `Output`

What a program wrote, and how it ended: `status: Int`, `stdout: Bytes`, `stderr: Bytes`.

| Signature | Description |
|---|---|
| `fn stdout_str(self) -> Str` / `fn stderr_str(self) -> Str` | as text; bytes that aren't UTF-8 become `\u{fffd}` |
| `Output.ok(stdout: Str) -> Output` | a program that wrote `stdout` and ended with 0, for fakes |
| `Output.failed(status: Int, stderr: Str) -> Output` | a program that failed, for fakes |

A program that a signal ended has the code 128 plus the number of the signal, as in a shell.

## `Child`

A program that runs, from `spawn`.

| Signature | Description |
|---|---|
| `child.stdin: ChildInput` | implements `Write` ([io](io.md)); `close()` ends the input |
| `child.stdout: Reader` / `child.stderr: Reader` | what the program writes ([io](io.md)). Read both when it writes much: it waits while nobody does |
| `fn wait(mut self) -> Int` | closes its input, waits for its end and returns its code |
| `fn try_wait(mut self) -> Option<Int>` | its code, or `none` while it runs; doesn't wait, and leaves its input open |
| `fn signal(mut self, s: Signal) -> ()` | sends it a signal of [os](os.md#signals), such as `.Terminate`, which a program can use to clean up. Does nothing when it has ended |
| `fn kill(mut self) -> ()` | ends it at once; it can't prevent that |

A `Child` that is dropped ends its program, as `kill` does. So does a task that is cancelled or runs out of time in `output`, `status` or `wait`.

To stop a program politely, ask first and wait for a limited time. When the time is over, `wait` is cancelled, and that ends the program:

```tsootr
fn stop(own child: Child) -> () with Clock {
    mut c = child;
    c.signal(.Terminate);
    timeout(5s) { discard(c.wait()); } catch { _ => {} };
}
```

## Errors

```tsootr fragment
// declared in std/process
@derive(Error, Eq, Debug, Copy)
variant ProcessError {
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

## The capability `Programs`

It has one method, and the functions of this page are built on it:

| Signature | Description |
|---|---|
| `fn start(self, c: Command, streams: Streams) -> Child fails ProcessError` | starts the program of `c`, without using `c.input` |

`Streams` says where its streams lead: `.Piped` to the `Child`, `.Shared` to those of this program, and `.SharedOutput` the same, except that its input comes from the `Child`. The `Child` is made with `Child.over(h, stdin: …, stdout: …, stderr: …)`, where `h` implements `ChildHandle`:

```tsootr fragment
// declared in std/process
trait ChildHandle: Send {
    fn wait(mut self) -> Int;                  // later calls give the same code
    fn try_wait(mut self) -> Option<Int>;
    fn signal(mut self, s: Signal) -> ();
    fn kill(mut self) -> ();
}
```

`ChildInput.over(w)` is an input that goes to any `Write`, and `ChildInput.closed()` one that is closed already.

`SystemPrograms` starts the programs of the computer, and `main` starts with it. Only `main` and `@integration` tests can name it ([capabilities](../reference/L0067.md)).

## Testing

`FakePrograms` ([testing](testing.md#fakes)) answers instead of real programs, and remembers what was started:

```tsootr
test "the commit is read without the line ending" {
    val programs = FakePrograms.new().on("git", fn(args) => Output.ok("abc123\n"));
    using Programs = programs {
        expect_eq(try current_commit("/srv/app"), "abc123");
    }
    expect_eq(programs.commands(), [["git", "log", "-1", "--format=%H"]]);
}
```

A program that isn't given with `on` fails with `NotFound`. `Output.failed(2, "no such branch")` is one that fails. A fake program has ended as soon as it is started: `try_wait` gives its code, and `signal` and `kill` do nothing.

## See also

- [os](os.md) for the environment, the arguments and the signals of this program.
- [io](io.md) for the streams of a `Child`.
- [cli](cli.md) for reading a command line, and [template](template.md) for literals such as <code>shell"…"</code>.

## Design rationale

- **No shell.** Building a command line as one string invites injection as soon as part of it comes from a user. Arguments are a list, and <code>shell"…"</code> splits a template safely when a string is more readable.
- **Shell syntax is refused, not ignored.** Passing `|` or `*` on as an ordinary argument would look right and do something else. The compiler says so instead.
- **A capability for programs alone.** A started program can do everything that the user can. A web service needs `Process` to shut down cleanly, and shouldn't be able to start programs because of that.
- **No program is left behind.** Dropping a `Child` ends it, so an early return or a cancelled task doesn't leave programs that nobody waits for.
