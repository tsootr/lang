# Capabilities

What code may do outside the program. This page explains the rules and shows one example for each idea. The exact rules are in [capabilities](../rules/10-capabilities.md) (`R10xx`). To learn the subject from the beginning, read [chapter 12](https://github.com/tsootr/book/blob/main/12-capabilities.md) of the book.

## The signature says it

A function that reads a file has `with Fs`. So has every function that calls it, up to `main` (R1006). A function without `with` can't do anything of that kind (R1007), which a reader sees without reading its body.

```tsootr compile_fail E1001
fn total(prices: List<Int>) -> Int {
    println("adding");          // `total` requires capability `Stdio`
    prices.iter().sum()
}
```

| Capability | For |
|---|---|
| `Stdio` | the terminal |
| `Fs` | files |
| `Net` | the network |
| `Env` | arguments and environment variables |
| `Clock` | the time |
| `Rand` | random numbers |
| `Process` | the process itself: signals and its end |
| `Programs` | other programs, which have all rights of the user (R1048) |
| `Log`, `Metrics`, `Gpu` | not finished (R1005) |

## Providing another implementation

A capability is a trait (R1001). `using` provides an implementation for everything that its block calls, however deep (R1009, R1012). That is how a test runs without the real world:

```tsootr
capability trait Users { fn name(self, id: Int) -> Str; }
struct Fake;
impl Users for Fake { fn name(self, id: Int) -> Str => "user {id}"; }
fn greet(id: Int) -> Str with Users => "Hello, {Users.name(id)}!";
println(using Users = Fake { greet(7) });
// Output: Hello, user 7!
```

The implementation can use the one from before, for example to add something to it (R1013).

A closure keeps the implementations that it needs (R1034), so it works the same wherever it is called. This is why a borrowed value can't stay an implementation after the block (R1018): the closure could outlive it.

## A value that needs a capability

Sometimes the trait names no capability, but the implementation needs one. Then the `impl` has the `with` (R1020). Making the value requires the capability (R1022), and using it doesn't:

```tsootr
struct TempFile { path: Str }
impl Drop for TempFile with Stdio {
    fn drop(mut self) -> () { println("delete {self.path}"); }
}
fn make(path: Str) -> TempFile with Stdio => TempFile { path };
fn finish(own file: TempFile) -> () {}      // destroys `file`, and needs nothing
finish(make("a.tmp"));
// Output: delete a.tmp
```

The value uses the implementations from the place where it was made (R1023).

## The rights of a program

`main` starts with the implementations of the system. Its `with` clause is the most that the program can do, in one line (R1038):

```tsootr
fn main() -> () with Stdio {
    println("this program can print, and nothing else");
}
// Output: this program can print, and nothing else
```

Without a clause, it holds every standard capability. The real implementations, such as `SystemFs`, can be named only in `main` and in `@integration` tests (R1040), so that no function gets around what its caller provides.

The compiler checks all this, and the operating system knows nothing of it (R1045). System code and C aren't checked, and `tsootr audit --caps` says where they are (R1044).

| Code | Holds |
|---|---|
| `main` | what its clause names (R1030, R1038) |
| a test | nothing (R1031) |
| an `@integration` test | what its clause names, for real (R1033) |
| a closure, a task | what the code around it holds (R1034, R1036) |
