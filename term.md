# Terminal output and prompts: `std/term`

Output for people at a terminal: colours and styles, tables, progress bars and spinners, and questions asked interactively (text, password, confirmation, choice from a list). Everything adapts when the output is not a terminal (a pipe, a file, a CI log): styles are dropped, progress bars print nothing, and prompts fail instead of waiting for an answer that will never come.

```tsootr
import std/term;
import std/term.{Styled, Table, TermSize, ProgressBar, Spinner, prompt};
```

Everything goes through `Stdio` ([io](io.md)), so tests capture the output and script the answers. For full-screen interfaces, see [tui](tui.md); for parsing the command line, see [cli](cli.md).

The examples use the `UserRepo` and `Orders` capabilities of [fixtures/term.tsr](fixtures/term.tsr).

```tsootr
import std/crypto.{password};

fn create_user(email: Str, admin: Bool, yes: Bool) -> () fails Error with Stdio, UserRepo, Rand {
    if admin && !yes {
        if !try prompt.confirm("Give {email} administrator rights?", default: false) { return; }
    }
    val initial = try prompt.password("Initial password", validate: fn(p) => p.len() >= 12, hint: "at least 12 characters");
    val user = try UserRepo.insert(email, password.hash(initial.reveal()));   // std/crypto
    term.println(term"{"✓".green()} created {email.bold()} {"(id {user.id})".dim()}");
}

fn list_users() -> () fails Error with Stdio, UserRepo {
    mut t = Table.new(["ID", "Email", "Role", "Created"]).align(0, .Right);
    for u in try UserRepo.all() {
        t.row([u.id.to_str(), u.email, u.role.show(), u.created_at.date().to_str()]);
    }
    term.print_table(t);
}
```

Guide: [17 — Tooling](https://github.com/tsootr/book/blob/main/17-tooling-and-ai.md) and the command-line tool in [examples/cli/admin.tsr](https://github.com/tsootr/examples/blob/main/cli/admin.tsr).

## Terminal detection

| Signature | Description |
|---|---|
| `term.is_terminal(s: Stream) -> Bool with Stdio` | `Stream` is `.Stdin`, `.Stdout` or `.Stderr` |
| `term.size() -> Option<TermSize> with Stdio` | `columns()` and `rows()`; `none` when standard output is not a terminal |
| `term.colors(s: Stream = .Stdout) -> ColorSupport with Stdio` | `.None`, `.Basic` (16 colours), `.Ansi256` or `.TrueColor` |

`term.colors` returns `.None` when the stream is not a terminal, when `NO_COLOR` is set to any value, or when `TERM` is `dumb`. `CLICOLOR_FORCE=1` forces colours on, for tools that show coloured output in CI logs; `NO_COLOR` is stronger. How many colours there are comes from `COLORTERM` (`truecolor` or `24bit`) and `TERM` (a name with `256color`). Programs don't need to check this themselves: the printing functions below apply it.

## Styles: `Styled` and `term"…"`

A `Styled` value is text with styles attached. Style methods are available on `Str` and on `Styled`, and they chain: `"failed".red().bold()`. They are the methods of the trait `Style`, which `import std/term;` puts in scope.

A style applies to the whole text, but a colour changes only the parts that have none yet: in `term"disk {"full".red()}".yellow()`, `full` stays red.

| Signature | Description |
|---|---|
| `fn bold(self) -> Styled`, `dim`, `italic`, `underline`, `strikethrough`, `reverse` | text styles; terminals that lack one show the text plainly |
| `fn red(self) -> Styled`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`, `black`, `gray` | foreground colour; `on_red`, `on_green`, … for the background |
| `fn color(self, c: Color) -> Styled`, `fn on(self, c: Color) -> Styled` | `Color.rgb(255, 128, 0)`, `Color.ansi(208)`; reduced to the nearest colour the terminal supports |
| `fn link(self, url: Url) -> Styled` | a clickable link in terminals that support it; elsewhere, the text only |
| `fn styled(self) -> Styled` | the text as it is, where a `Styled` is needed: `if ok { "on".green() } else { "off".styled() }` |
| `fn width(self) -> Int` | of a `Styled`: the number of columns it takes, counting wide characters as 2 ([unicode](unicode.md)) |
| `fn plain(self) -> Str` | of a `Styled`: the text without styles; also its `Show` form |

The `term"…"` template literal builds a `Styled` from text and values. Each `{…}` can be a `Styled` value, which keeps its styles, or any `Show` value, inserted as plain text.

**Text inserted into a `term"…"` literal can't control the terminal.** Control characters in inserted values (the escape character, carriage returns, backspaces) are replaced with [visible escapes](https://github.com/tsootr/lang/blob/main/docs/rules/22-built-in-types.md#how-values-are-shown), so a user name or a log message containing escape sequences can't move the cursor, change the window title or hide earlier output. Interpolating a `Styled` into an ordinary string (`"{x}"`) gives its plain text.

The same characters are made visible in a `Str` that gets a style or is printed with the functions below, except for line feeds and tabs, which stay. The text of the literal itself can't contain them at all: `term"\u{1B}[2J"` is a compile error (`E1308`).

| Signature | Description |
|---|---|
| `term.print<S: Style>(s: S) -> () with Stdio`, `term.println<S: Style>(s: S) -> () with Stdio` | standard output, with styles if it supports them; accept `Styled` and `Str` |
| `term.eprint<S: Style>(s: S) -> () with Stdio`, `term.eprintln<S: Style>(s: S) -> () with Stdio` | standard error |
| `term.render(s: Styled, colors: ColorSupport) -> Str` | the text with escape sequences for the given support, to write elsewhere |

```tsootr
val name = "evil\u{1B}[2J";                           // contains an escape sequence
val line = term"{"✓".green()} saved {"report.csv".bold()} for {name}";
term.println(line);                                  // standard output of doc examples is not a terminal
// Output: ✓ saved report.csv for evil\u{1b}[2J
```

The escape character in `name` is shown as `\u{1b}` instead of clearing the screen.

## Tables

| Signature | Description |
|---|---|
| `Table.new(header: List<Str>) -> Table` | a table with these column titles |
| `fn row<S: Style>(mut self, cells: List<S>) -> ()` | adds a row of `Str` or `Styled` cells. Panics when there isn't one for each column |
| `fn align(own self, column: Int, a: Align) -> Table` | the first column has number 0; `.Left` (default), `.Right` (for numbers), `.Center` |
| `fn max_width(own self, column: Int, w: Int) -> Table` | longer cells are cut with `…` |
| `fn border(own self, b: Border) -> Table` | `.None` (default: columns separated by spaces), `.Ascii`, `.Rounded` |
| `term.print_table(t: Table) -> () with Stdio` | fits the terminal width by shortening the widest columns; when standard output is not a terminal, prints every cell in full, separated by tabs, so `cut` and `awk` can read it. Line feeds and tabs in a cell are shown as `\n` and `\t` |
| `fn to_str(self, width: Option<Int> = none) -> Str` | the table as text without styles, fitted to `width` columns if given |

```tsootr
mut disks = Table.new(["Disk", "Used"]).align(1, .Right).border(.Rounded);
disks.row(["/", "41 %"]);
disks.row(["/home", "100 %"]);
println(disks.to_str());
// Output:
// ╭───────┬───────╮
// │ Disk  │  Used │
// ├───────┼───────┤
// │ /     │  41 % │
// │ /home │ 100 % │
// ╰───────┴───────╯
```

For output that other programs read, a `--json` option that prints `json.encode(rows)` ([json](json.md)) is more robust than parsing a table.

## Progress bars and spinners

```tsootr no_run
fn recompute_all() -> () fails Error with Stdio, Orders {
    val orders = try Orders.missing_totals();
    mut bar = ProgressBar.new(orders.len(), label: "Recomputing totals");
    for o in orders {
        try Orders.recompute(o.id);
        bar.inc(1);
    }
    bar.finish("done");                               // "Recomputing totals ███████████ 1204/1204 done"
}
```

| Signature | Description |
|---|---|
| `ProgressBar.new(total: Int, label: Str = "") -> ProgressBar with Stdio, Clock` | shows the count, percentage, rate and estimated time left |
| `ProgressBar.bytes(total: Int, label: Str = "") -> ProgressBar with Stdio, Clock` | the same, with sizes and rates in bytes (`12.4 MB/s`) |
| `fn inc(mut self, n: Int) -> ()`, `fn set(mut self, n: Int) -> ()` | advances by `n`; sets the position |
| `fn message(mut self, s: Str) -> ()` | text after the bar, such as the current item |
| `fn finish(own self, s: Str = "") -> ()` | leaves the final state on screen; `fn clear(own self) -> ()` removes it |
| `Spinner.new(label: Str) -> Spinner with Stdio, Clock` | for work of unknown length; same `message`, `finish` and `clear` |
| `fn wrap(self, r: R) -> Read` | on `ProgressBar`: advances as bytes are read through it ([io](io.md)) |

Progress is drawn on standard error, at most 15 times a second however often `inc` is called, so it costs almost nothing in a tight loop. When standard error is not a terminal, nothing is drawn, and `finish` prints a single line, `label: message`, so logs of scripted runs still record the result. A bar dropped without `finish` is cleared.

While a bar is visible, `term.println` and log lines written to standard error ([log](log.md)) appear above it instead of breaking it. Several bars at once: `ProgressGroup.new()`, then `fn add(mut self, b: ProgressBar) -> ProgressBar`.

## Prompts

| Signature | Description |
|---|---|
| `prompt.text(question: Str, default: Option<Str> = none, validate: fn(Str) -> Bool = fn(_) => true, hint: Str = "") -> Str fails PromptError with Stdio` | asks again with `hint` while `validate` returns `false` |
| `prompt.password(question: Str, validate: fn(Str) -> Bool = fn(_) => true, hint: Str = "") -> Secret fails PromptError with Stdio` | the typed characters are not shown; `Secret` is redacted in `Show`/`Debug`, `fn reveal(self) -> Str` |
| `prompt.confirm(question: Str, default: Bool) -> Bool fails PromptError with Stdio` | `[y/N]` or `[Y/n]`; Enter takes the default |
| `prompt.select<T: Show>(question: Str, options: List<T>, default: Int = 0) -> T fails PromptError with Stdio` | moved with the arrow keys, or chosen by typing to filter |
| `prompt.multi_select<T: Show>(question: Str, options: List<T>, selected: List<Int> = []) -> List<T> fails PromptError with Stdio` | Space toggles, Enter accepts |
| `prompt.parse<T: Parse>(question: Str, default: Option<T> = none) -> T fails PromptError with Stdio` | asks again until the answer parses: `prompt.parse<Int>("How many workers?")` |

**Scripts never hang on a prompt.** When standard input is not a terminal, every prompt fails at once with `NotInteractive`, naming the question. A command that asks for confirmation should accept `--yes` to skip it, and pass required values as options with a prompt only as a fallback:

```tsootr no_run
fn email_from(args: CreateArgs) -> Str fails PromptError with Stdio =>
    args.email ?? try prompt.text("Email");     // `shop user create` asks; `shop user create --email …` doesn't
```

Ctrl-C during a prompt fails with `Cancelled`, which a command usually lets propagate to end the program.

## Errors

```tsootr fragment
// declared in std/term
@derive(Error, Eq, Debug)
enum PromptError {
    @{ msg: "cannot ask {question:?}: standard input is not a terminal (pass the value as an option)" }
    NotInteractive(question: Str),

    @{ msg: "prompt cancelled" }
    Cancelled,

    @{ msg: "{cause}", source: cause }
    Io(cause: IoError),
}
```

## Testing

`CaptureStdio` ([testing](testing.md#fakes)) can pretend to be a terminal of a given size and colour support. Prompts then read their answers from the scripted input, one line per prompt; `CaptureStdio.keys` scripts arrow keys and Space for `select` and `multi_select`.

```tsootr
import std/testing.{CaptureStdio, SeededRand};

test "creating an admin asks for confirmation" {
    val io = CaptureStdio.new(stdin: "y\ncorrect horse battery\n", terminal: some(TermSize(80, 24)));
    using Stdio = io, UserRepo = InMemoryUserRepo.new(), Rand = SeededRand.new(1) {
        try create_user("ada@example.com", admin: true, yes: false);
        expect(io.stdout().contains("Give ada@example.com administrator rights? [y/N]"));
        expect(io.stdout().contains("✓ created ada@example.com"));
    }
}

test "without a terminal, prompts fail instead of waiting" {
    using Stdio = CaptureStdio.new(stdin: "y\n") {           // input is there, but it is not a terminal
        expect_err(prompt.confirm("Proceed?", default: false), .NotInteractive(..));
    }
}
```

`colors` defaults to `.None` in `CaptureStdio`, so captured output is plain text; pass `colors: .Basic` to check styles, which then appear as readable markers such as `[bold]…[/bold]`, `[on_red]…[/on_red]` or `[color 208]…[/color]` instead of raw escape sequences. Progress bars are drawn into `stderr()` only when `terminal:` is set.

## See also

- [cli](cli.md) for parsing arguments, and [tui](tui.md) for full-screen interfaces.
- [io](io.md) for raw streams, and [unicode](unicode.md) for display width.
- [testing](testing.md#fakes) for `CaptureStdio`.
- [21](https://github.com/tsootr/book/blob/main/21-project-log-analyzer.md) for a tool whose output adapts to terminals and pipes.

## Design rationale

- **Adapt to where the output goes.** The same program is run by people and by scripts. Dropping styles and progress bars when the output isn't a terminal, and failing prompts instead of waiting, makes one code path correct for both.
- **Inserted text can't control the terminal.** Log messages and user names often come from outside; escaping control characters in `term"…"` stops them from rewriting the screen.
- **Through `Stdio`.** Output and answers go through a capability, so tests script the answers and check the output, terminal or not.
