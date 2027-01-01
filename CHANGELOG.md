# Change log

What changed in the language, the standard library and the compiler, for each [version](docs/rules/30-versions.md). The newest one is at the top. *Next version* has the changes that aren't published yet.

## Next version

### Broken

- The types that own and share a value have names that say what they do ([std/sync](docs/std/sync.md)). To change a program, replace the names; nothing else is different. Before 1.0.0, a name of the core can change in this way ([R3008](docs/rules/30-versions.md#r3008-the-core-is-broken-only-for-a-mistake-in-the-language)).

  | Before | Now |
  |---|---|
  | `Box` | `SinglePtr` |
  | `Rc` | `SharedPtr` |
  | `Arc` | `SyncSharedPtr` |
  | `Weak` | `WeakPtr` |
  | `Cell` | `CheckedPtr` |

### Added

- The [layout of `tsootr fmt`](docs/rules/31-layout.md) has rules.
- `tsootr build --release` makes a [release build](docs/reference/tool.md#building), which checks no [contract](docs/rules/17-contracts.md#checking) and warns about each `todo()` that the program can reach. An optimiser makes the program faster. So far, it keeps fewer variables in memory.
- The capability `Programs` of [std/os](docs/std/os.md#other-programs-command-capability-programs) starts other programs, with `Command`. `Std` includes it, and so does a `main` without a clause.
- `fs.set_executable`, and `executable` in `Metadata`.
- The [standard library](std/README.md) and its [pages](docs/std/README.md) are in the repository `lang`.
- [std/toml](docs/std/toml.md) reads and writes TOML files.
- The lint `needless-try` reports a `try` before something that can't fail ([R0716](docs/rules/07-errors.md#r0716-try-passes-the-error-on)).
- The lint `needless-errdefer` reports an `errdefer` in code that can't fail ([R2023](docs/rules/20-life-of-a-value.md#r2023-errdefer-runs-only-after-an-error)).

### Corrected

- Reading through a `subscript` with `mut self` needs a value that can change ([R0362](docs/rules/03-memory.md#r0362-what-a-subscript-lends-can-change-when-its-base-can)). Before, `g[0]` could change a `val`, and free memory that was still in use. To change a program, declare the variable with `mut`, or write `self` and keep what changes in a `CheckedPtr`.
- When a field of a struct panics while it is destroyed, the other fields are still destroyed, also one that was moved on only some of the ways ([R2011](docs/rules/20-life-of-a-value.md#r2011-a-panic-in-drop-doesnt-stop-the-destruction)). The older compiler `bootstrap` forgets that one.
- A stack trace names a module by its last part, also in a folder: `inner.f`, and not `deep/inner.f`. A function in a function is written in the same way, and not as `{f at 50}` ([R1214](docs/rules/12-modules.md#r1214-how-messages-name-a-module)).
- An error about a variable that a closure captured marks the right place: the argument beside the closure, or the name in its capture list. It could mark a name inside the closure instead. For `fn[xs]`, the advice is `xs = xs.copy()`.
- The names of one pattern of a list stand for different elements, so `[mut a, mut b]` can be used together, also by two tasks ([R0374](docs/rules/03-memory.md#r0374-two-elements-of-a-collection-count-as-the-same-value)). It was an error before.
- A part of an element that nothing uses, as in `xs[5].name;`, is still looked up. So a wrong position panics, and a list that was moved before is an error ([R0270](docs/rules/02-expressions.md#r0270-an-index-outside-a-collection-panics)). It was left out before.
- A name with `mut` in an arm with a guard takes its part of the value only when the guard is true, so the next arm can use it ([R0335](docs/rules/03-memory.md#r0335-a-guard-only-borrows-the-variables-of-its-pattern)). Such a program was an error before.
- With `T: Add + Sub`, the results of `a + b` and `a - b` have two different types ([R2308](docs/rules/23-generics.md#r2308-two-bounds-with-the-same-associated-type-are-ambiguous)). The older compiler `bootstrap` still mixes them.
- A variable that a `defer` uses can be moved and get a new value, as in `val old = a; a = b;`, when nothing in between can panic ([R2021](docs/rules/20-life-of-a-value.md#r2021-defer-runs-when-its-scope-is-left)). It was an error before.
- A `mut` parameter that has no value at the end of the function is reported at the move that no new value follows ([R0327](docs/rules/03-memory.md#r0327-a-mut-parameter-can-be-moved-out-when-it-gets-a-new-value)). It was reported at the first move, also if a new value came after that one.
- A type or trait that another module hides is an error also when it is written with its module, as in `p: shapes.Hidden` ([R1222](docs/rules/12-modules.md#r1222-who-can-see-an-item)). It was accepted before.
- A member of a workspace without a package is an error also when the workspace is a package itself ([R1250](docs/rules/12-modules.md#r1250-each-member-of-a-workspace-has-a-package)).
- The arguments of a type are checked also where the type stands behind an alias, as in `type Many<T> = List<Shown<T>>`, and where an alias is one of them ([R2324](docs/rules/23-generics.md#r2324-an-alias-needs-no-bounds)). Some wrong types were accepted before.
- Some wrong operators are errors: `+%`, `-%` and `*%` on numbers with a fraction, a variable `Float` times a `Duration`, and `n *= 2s` and `d /= 2s`, whose results don't fit the variable ([R2124](docs/rules/21-numbers-and-operators.md#r2124----and--wrap-around), [R2129](docs/rules/21-numbers-and-operators.md#r2129-an-integer-times-a-duration-scales-it)). A literal that is too large for one of the small floats, such as `Float16`, is one, too ([R2105](docs/rules/21-numbers-and-operators.md#r2105-a-literal-fits-its-type)).
- What isn't the name of a derive in `@derive(…)`, such as `List<Int>` or `5`, is an error ([R1326](docs/rules/13-compile-time.md#r1326-the-names-of-derives-are-only-in-derive)). It was ignored before.
- A `comptime fn` with a `with` clause is an error ([R1303](docs/rules/13-compile-time.md#r1303-any-function-without-capabilities-can-run-during-compilation)). It was accepted before, but no capability was there.
- A name in the pattern of `expect_err` or `expect_match` can't be one that the test already has ([R0136](docs/rules/01-names.md#r0136-a-visible-name-of-the-function-cant-be-declared-again)). It was accepted before, but nothing was compared with it.
- `test group ""` is an error, and so are two functions of a test group with the same name ([R2403](docs/rules/24-tests.md#r2403-test-group-name----holds-tests), [R2404](docs/rules/24-tests.md#r2404-the-functions-of-a-group-are-visible-only-in-it)). They were accepted before.
- A function without a body, or with `@extern`, in a test group is an error ([R2503](docs/rules/25-calling-c.md#r2503-a-function-of-c-is-declared-in-a-module), [R2505](docs/rules/25-calling-c.md#r2505-extern-and-a-body-exclude-each-other)). It was accepted before.
- An address in the bounds of a public function is an error, as in its parameters, and `@system impl Send` for only one length of a type is one, too ([R1913](docs/rules/19-system-layer.md#r1913-a-pub-function-with-an-address-is-system), [R1928](docs/rules/19-system-layer.md#r1928-an-impl-of-send-has-no-other-bounds)). `@{ system }` is accepted before a function with a `Safety:` text.
- An import with an empty list, `import ~/users.{};`, is an unused import ([R1216](docs/rules/12-modules.md#r1216-an-import-that-the-file-doesnt-use-is-an-error)).
- An import is unused also when its word is in the file only as the name of something else, such as a field or a variable ([R1216](docs/rules/12-modules.md#r1216-an-import-that-the-file-doesnt-use-is-an-error)). It was accepted before.
- A mistake in `tsootr.toml` is one error, and doesn't lead to others.
- A loop in the action of a `defer` works also when a panic runs the action, and the loop declares a value that is dropped.
- `../lib` can be a member of a workspace.
- `tsootr build` and `run` end with the code 2 if the package has no program to build.
- `tsootr fmt` keeps the code as it is when comments stand in unusual places. After a `/* … */` with several lines, it could write spaces into the middle of a line, and it could write `pub(pkg,)`.
- A type, a trait or another declaration inside a function is an error, except for a function ([R0464](docs/rules/04-functions.md#r0464-no-other-declaration-can-be-inside-a-function)). It was accepted before, but nothing could use it.
- A reserved word can be a name behind `?.` as well: `child?.spawn()`.
- `pub` before a declaration in a function is an error also behind an attribute ([R1249](docs/rules/12-modules.md#r1249-a-declaration-in-a-function-has-no-pub)).
- `tsootr fmt` writes no space in `child.spawn()` and `fn none()`, where the name is a reserved word.
- `tsootr fmt` ends a line before each `|` of a long pattern, as before other operators ([R3135](docs/rules/31-layout.md#r3135-a-line-begins-with-the--between-patterns)), and doesn't follow links to directories.
- `build`, `run` and `test` show what the [lints](docs/rules/29-tool.md#lints) found, like `check`.
- An operator whose left side leaves, as in `{ return; } == 1`, and a sum that begins with a block, as in `(if c { 1 } else { 2 }) + 3;`, are accepted.
- A use after a move is also found where the value is never needed, as in `[a.x, panic("b")]`.
- Some patterns that had no meaning are errors:
  - an alternative or a range that never matches, as in `1 | 1` and `5..1` ([R0225](docs/rules/02-expressions.md#r0225-an-arm-that-can-never-run-is-an-error));
  - two `..` in a list, `Cash()` for a variant without fields, and `Coin.Cash` for a value of another enum ([R0230](docs/rules/02-expressions.md#r0230-what-a-pattern-matches));
  - a field that a pattern names twice, and a `..` before other fields ([R0231](docs/rules/02-expressions.md#r0231-a-pattern-names-every-field-or-ends-with-)).
- Two texts in a `match` that are written differently, such as `"a"` and `"\u{61}"`, are the same pattern.
- A `match` with a range for every value of a type, such as `0..=99` and `100..=255` for `UInt8`, needs no `_`.
- A `match` on a list, whose arms look at the start and at the end, could be accepted although a longer list had no arm.
- Some mistakes with errors are found, which were accepted before:
  - `try` on an `Option` in a function that doesn't return an `Option` ([R0706](docs/rules/07-errors.md#r0706-try-on-an-option-returns-none));
  - an error that leaves a default value ([R0716](docs/rules/07-errors.md#r0716-try-passes-the-error-on));
  - a type that stands twice in a `fails` ([R0707](docs/rules/07-errors.md#r0707-a-function-lists-its-errors-in-fails));
  - an alternative that never matches in an arm of a `catch` ([R0727](docs/rules/07-errors.md#r0727-an-arm-of-catch-that-can-never-run-is-an-error));
  - `msg` on a whole enum ([R0747](docs/rules/07-errors.md#r0747-the-attributes-of-an-error-stand-on-the-struct-or-the-variant));
  - a change through `?.` of a value that is shared, as in `m?.add()` for an `Option<Rc<T>>` ([R2027](docs/rules/20-life-of-a-value.md#r2027-a-shared-value-cant-change)).
- An error whose `source` isn't its only field gets no `From` from it. Before, a program that used it was accepted and stopped. `source: 0` gives one, too ([R0741](docs/rules/07-errors.md#r0741-deriveerror-writes-error-and-show-from-attributes)).
- `err(e) => fail e` works where a `Result` has several errors and the function fails with all of them.
- An arm of `catch` can name an error with its module, as in `stats.EmptyInput`, and by another name from an import ([R0724](docs/rules/07-errors.md#r0724-what-an-arm-of-catch-can-name)).
- `(-0.0).abs()` is `0.0`.
- Some capabilities and tasks that had no clear meaning are errors:
  - a capability with type parameters or associated types ([R1001](docs/rules/10-capabilities.md#r1001-a-capability-is-a-trait-with-capability-before-it));
  - the same capability twice in a `with` or a `using` ([R1006](docs/rules/10-capabilities.md#r1006-a-function-names-the-capabilities-that-it-requires), [R1009](docs/rules/10-capabilities.md#r1009-using-provides-an-implementation-for-a-block));
  - a `with` on a function type ([R0457](docs/rules/04-functions.md#r0457-how-a-function-type-is-written)), which was ignored;
  - a `Task` or a `Spawner` that is inside the type of a parameter, or becomes a trait type ([R0909](docs/rules/09-tasks.md#r0909-a-task-cant-leave-its-scope)), and a `Task` from a function call that a task of an outer scope uses ([R0922](docs/rules/09-tasks.md#r0922-only-the-tasks-of-a-scope-use-its-task-and-spawner)).
- `@derive(Error)` writes no `From` for a type that is the `source` of two variants ([R0741](docs/rules/07-errors.md#r0741-deriveerror-writes-error-and-show-from-attributes)). It took one of them before.
- `_ = spawn f();` is accepted, and so is a `race` whose tasks give the same type where a trait type is wanted.
- A `return` in a `parallel for` or a `timeout` doesn't leave the scope around it, so a `join` behind it still counts ([R0935](docs/rules/09-tasks.md#r0935-when-a-task-is-surely-joined)).
- A function inside a function can have bounds of its own and default values, and its attributes are checked. It is there from its declaration to the end of the block ([R0406](docs/rules/04-functions.md#r0406-functions-can-be-declared-inside-functions)), and it doesn't see the type parameters and the `Self` around it ([R0407](docs/rules/04-functions.md#r0407-a-nested-function-doesnt-see-the-variables-around-it)): a program that used them was accepted, but didn't work.
- The default value of a contract's parameter is checked, and can be used ([R1707](docs/rules/17-contracts.md#r1707-a-contract-is-also-a-function)).
- A contract without a condition, `contract a() { }`, is an error ([R1702](docs/rules/17-contracts.md#r1702-a-contract-can-have-several-clauses)).
- Some mistakes in tests are errors:
  - a test without a name, `test "" { }` ([R2401](docs/rules/24-tests.md#r2401-test-name----declares-a-test));
  - something else than tests, functions and groups in a group, and an attribute on a group ([R2403](docs/rules/24-tests.md#r2403-test-group-name----holds-tests), [R2436](docs/rules/24-tests.md#r2436-an-attribute-of-a-test-is-only-for-tests)), which were ignored;
  - a mistake in the signature of a function in a group;
  - `for some(x) in …` behind the name of a test ([R0238](docs/rules/02-expressions.md#r0238-some-places-need-a-pattern-that-always-matches)), which stopped the test runner at a row that didn't match;
  - an `@integration` test with a capability that the program declares itself ([R1033](docs/rules/10-capabilities.md#r1033-an-integration-test-holds-the-real-implementations)).
- Before `val x: T;` has its value, only an assignment of the whole value is accepted, not `x.n = 1` or `f(&x)` ([R0125](docs/rules/01-names.md#r0125-nothing-inside-a-val-changes)).
- Tasks can no longer change an implementation of a capability at the same time: a capability requires `Send`, and none of its methods has `mut self` ([R1049](docs/rules/10-capabilities.md#r1049-tasks-can-share-what-a-capability-stands-for)).
- In `fn f() -> fn() -> () with Stdio`, the `with` belongs to `f` ([R0465](docs/rules/04-functions.md#r0465-behind-a-function-type-as-a-result-with-belongs-to-the-function)).
- A `catch` on something that never gives a value has the type of its handler, as in `timeout(1s) { loop { … } } catch { TimedOut => 1 }` ([R0763](docs/rules/07-errors.md#r0763-if-there-is-never-a-value-the-handler-says-the-type)).
- When a task takes a variable, an error about it marks the use that takes it, and not an earlier one in the task that only reads. For a `timeout`, it marks the variable and not the time.
- A chain of iterators in a `scope` with a task that can fail borrows its variables only until it is used up ([R0451](docs/rules/04-functions.md#r0451-the-borrows-last-until-the-chain-is-used-up)). They couldn't be changed after the scope before.
- A `race` whose value nothing uses can have tasks of any type, as in `race { spawn { 1 }; };` ([R0954](docs/rules/09-tasks.md#r0954-race----gives-the-first-success)). They had to give `()` before.
- A `for` takes a range of numbers that is stored in a variable, as it takes every other iterator ([R0278](docs/rules/02-expressions.md#r0278-for-x-in-it-takes-an-iterator)). To use the range again, write `for n in r.copy()`. It was only read before, although a range of characters was taken.
- `spawn f(xs[0])` with an element that can't be moved is one error. A second one said that `xs` was moved.

## 0.0.1

28 December 2026.

The first version. The [core](docs/rules/30-versions.md#the-core) is frozen from here on. The [grammar](https://github.com/tsootr/reference/blob/main/grammar.md#changes-since-version-0) lists the changes of the syntax that came before.
