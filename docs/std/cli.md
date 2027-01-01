# Command-line programs: `std/cli`

Parsing a program's command line into typed values: subcommands, options, flags and positional arguments, with generated help. A web service uses it to add admin commands to the same binary: `shop serve` runs the server, `shop user create ada@example.com --admin` and `shop jobs retry --failed` do maintenance against the same database and configuration.

```tsootr
import std/cli;
```

Parsing reads the arguments through `Env`; printing help needs `Stdio`.

```tsootr
/// Shop: the web shop and its admin commands.
@derive(Cli, Eq, Debug)
@cli(version: "1.4.0")
variant Command {
    /// Run the HTTP server.
    Serve(ServeArgs),
    /// Apply pending database migrations.
    Migrate,
    /// Manage user accounts.
    User(UserCommand),
}

@derive(Cli, Eq, Debug)
struct ServeArgs {
    /// Port to listen on.
    @cli(short: 'p', env: "PORT") port: Int = 8080,
}

@derive(Cli, Eq, Debug)
variant UserCommand {
    /// Create an account.
    Create(CreateUser),
    /// Disable an account; its data is kept.
    Disable(@cli(positional) email: Str),
}

@derive(Cli, Eq, Debug)
struct CreateUser {
    /// Email address of the new user.
    @cli(positional) email: Str,
    /// Give the account administrator rights.
    admin: Bool = false,
}

val cmd = try cli.parse_from<Command>(["user", "create", "ada@example.com", "--admin"]);
println("{cmd:?}");
println(try cli.parse_from<Command>(["serve", "-p", "9000"]) == Command.Serve(ServeArgs { port: 9000 }));
// Output:
// User(Create(CreateUser { email: "ada@example.com", admin: true }))
// true
```

In the program, `main` parses its own arguments and dispatches:

```tsootr no_run
# fn serve(port: Int) -> () fails Error {}
# fn migrate() -> () fails Error {}
# fn create_user(email: Str, admin: Bool) -> () fails Error {}
# fn disable_user(email: Str) -> () fails Error {}
fn main() -> () fails Error {
    match cli.parse_or_exit<Command>() {
        .Serve(args) => try serve(args.port),
        .Migrate => try migrate(),
        .User(.Create(u)) => try create_user(u.email, u.admin),
        .User(.Disable(email)) => try disable_user(email),
    }
}
```

Guide: [02 — Basics](https://github.com/tsootr/book/blob/main/02-basics.md) for `main`, and [examples/cli/admin.tsr](https://github.com/tsootr/examples/blob/main/cli/admin.tsr) for a complete admin tool.

```
$ shop user create ada@example.com --admin
$ shop user --help
Manage user accounts.

Usage: shop user <command>

Commands:
  create   Create an account.
  disable  Disable an account; its data is kept.

Options:
  -h, --help  Print help
```

## How the command line maps to types

| Declared | Command line |
|---|---|
| a variant | one subcommand per case, in kebab case: `Serve` is `serve`, `ResetPassword` is `reset-password` |
| a case with a `@derive(Cli)` struct or variant | its arguments, or a further level of subcommands (`shop user create`) |
| a case with no data | a subcommand without arguments (`shop migrate`) |
| a struct field | an option named after the field in kebab case: `max_age` is `--max-age <value>` |
| a `Bool` field | a flag without a value: `--admin`; `--no-admin` sets it to `false`. Without either, it has the field's default, or `false` |
| an `Option<T>` field | an optional option |
| a `List<T>` field | an option that can be repeated (`--tag a --tag b`) or a list of positional arguments |
| a field with a default | optional; otherwise the option is required |
| `/// doc comment` | the help text of the command or option |

Values are parsed with the field type's `Parse` implementation, like configuration ([config](config.md#the-config-derive)): numbers, `Duration` (`--timeout 30s`, `--timeout 1h30m`), `Time`, `Date`, `Path`, `Uuid`, [`Secret`](#secrets). A variant without data needs no `Parse`: its values are the names of its cases in kebab case (`--format json`). The default of an option appears in the help text, so its type also implements `Show`, unless it is such a variant.

| Attribute | Effect |
|---|---|
| `@cli(positional)` | an argument given by position instead of by name; positional fields are taken in declaration order |
| `@cli(short: 'p')` | also `-p <value>`; short flags can be grouped: `-vq` |
| `@cli(flag: "name")` | the long name, instead of the field name in kebab case |
| `@cli(env: "NAME")` | read from the environment variable when the option is not given |
| `@cli(hidden)` | not shown in help |
| `@cli(flatten)` | the fields of another struct, such as global options or a `@derive(Config)` struct, as options of this command |
| on the type: `@cli(version: "…")` | adds `--version` |
| on the type: `@cli(name: "…")` | the program name in help; by default, the name it was invoked with, without the directory. `help` and `parse_from`, which don't read the environment, use the name of the package |

On a case, `@cli(name: "…")` gives the subcommand another name, and `@cli(hidden)` leaves it out of the help text.

A value can also follow a `=`: `--port=9000`. An option given twice has the last value, except a `List`, which keeps all. An argument that starts with `-` is a value only when it is a negative number, or `-` alone; otherwise write `--log=-draft.txt`. The options of a command can be given before a subcommand or after it: `shop --verbose serve` and `shop serve --verbose` do the same. The help text of the subcommand lists them as global options.

`--` ends the options: everything after it is positional, even if it starts with `-`.

## Functions

| Signature | Description |
|---|---|
| `cli.parse<T: Cli>() -> T fails CliError with Env` | parses `env.args()` |
| `cli.parse_from<T: Cli>(args: List<Str>) -> T fails CliError` | parses the given arguments, without the program name; for tests. It doesn't read the environment, so options with `env` have only their defaults |
| `cli.parse_or_exit<T: Cli>() -> T with Env, Stdio, Process` | the usual choice in `main`: on `--help` or `--version` prints to standard output and exits with code 0; on a usage error prints the error and a short usage line to standard error and exits with code 2 |
| `cli.help<T: Cli>(command: List<Str> = []) -> Str` | the help text of a command: `cli.help<Command>(["user", "create"])` |
| `cli.completions<T: Cli>(shell: Shell) -> Str` | the [completion script](#completions) of the program for `.Bash`, `.Zsh`, `.Fish` or `.Pwsh` (PowerShell) |

An unknown subcommand or option gets a suggestion when a known one is close: `unknown command "creat"; did you mean "create"?`.

## Completions

With a completion script, the Tab key completes the commands and options of the program. `cli.completions` makes the script from the same type as the help text, so a new option needs no further work. Print it from a command:

```tsootr
import std/cli.{Shell};

/// Shop: the web shop.
@derive(Cli)
@cli(name: "shop")
variant Shop {
    /// Run the HTTP server.
    Serve,
    /// Print the completion script of a shell.
    @cli(hidden) Completions(@cli(positional) shell: Shell),
}

match try cli.parse_from<Shop>(["completions", "fish"]) {
    .Serve => println("serving"),
    .Completions(shell) => println(cli.completions<Shop>(shell).contains("Run the HTTP server.")),
}
// Output: true
```

The user installs it once:

| Shell | Command |
|---|---|
| Bash, with the package `bash-completion` | `shop completions bash > ~/.local/share/bash-completion/completions/shop` |
| Zsh, with a directory of `$fpath` that the user can write to | `shop completions zsh > ~/.zfunc/_shop` |
| fish | `shop completions fish > ~/.config/fish/completions/shop.fish` |
| PowerShell, in the file `$PROFILE` | `shop completions pwsh \| Out-String \| Invoke-Expression` |

The script completes:

- the commands below the one that is typed so far;
- the options of that command and of the commands above it, in their long form (also `--no-color` for a flag that is on by default), and `--help`; `--version` where it exists;
- the values of an option or argument whose type is a variant without data: `--format` offers `json` and `text`;
- the names of files for every other value.

Hidden commands, options and arguments are left out. PowerShell itself offers the names of files wherever the script has nothing to offer. Except in Bash, the first line of the doc comment stands next to each command and option. The script never starts the program, so it contains nothing that is only known while the program runs, such as the names of users. It is for the name in the help text: `@cli(name: "…")`, or the name of the package. If the program is installed with another name, set it there.

## Secrets

An option of the type [`Secret`](secret.md) is read like any text, and hidden in the help text, in `Debug` and in logs:

```tsootr
import std/secret.{Secret};

@derive(Cli, Eq, Debug)
struct Login {
    user: Str,
    /// The token of the account.
    @cli(env: "SHOP_TOKEN") token: Secret,
}

println("{try cli.parse_from<Login>(["--user", "ada", "--token", "t0p-s3cret"]):?}");
// Output: Login { user: "ada", token: *** }
```

Every user of the computer can see the arguments of a running program, and the shell keeps them in its history. Give such an option an `env`, as here, and use the variable outside of tests.

## Commands and configuration

Admin commands need the same settings as the server: the database URL, the Redis URL. Flatten the configuration struct into the top-level command, and every subcommand accepts it, from the environment, a file or flags ([config](config.md)):

```tsootr no_run
import std/config;
import std/sql/postgres;
import std/sql.{Db};
# @derive(Config, Eq, Debug)
# struct AppConfig { @config(env: "DATABASE_URL", secret) database_url: Str }
# fn run_migrations(db: Db) -> () fails Error {}

@derive(Cli, Eq, Debug)
struct Args {
    @cli(flatten) config: AppConfig,          // the @derive(Config) struct of the service
    @cli(flatten) command: Command,
}

fn main() -> () fails Error {
    val args = cli.parse_or_exit<Args>();
    val db = try postgres.connect(args.config.database_url);
    match args.command {
        .Serve(s) => println("serving on port {s.port}"),
        .Migrate => try run_migrations(db),
        .User(_) => println("user maintenance"),
    }
}
```

A flattened `@derive(Config)` struct keeps all its sources: its fields can still come from the file and environment variables, and the command-line value, if given, wins.

For prompts, tables and progress bars in admin commands, see [term](term.md). For full-screen interfaces, see [tui](tui.md).

## Exit codes

`cli.parse_or_exit` exits with code 2 for a usage error, distinct from code 1 (`main` failed) ([runtime](../rules/README.md#runtime--the-end-of-a-program)). Scripts that call an admin command can tell "wrong arguments" from "the operation failed".

## Errors

```tsootr fragment
// declared in std/cli
@derive(Error, Eq, Debug)
variant CliError {
    @{ msg: "unknown command {name:?}{hint}" }
    UnknownCommand(name: Str, hint: Str),

    @{ msg: "unknown option {name}{hint}" }
    UnknownOption(name: Str, hint: Str),

    @{ msg: "missing required argument {name}" }
    Missing(name: Str),

    @{ msg: "option {name} needs a value" }
    NoValue(name: Str),

    @{ msg: "invalid value {value:?} for {name}: {reason}" }
    Invalid(name: Str, value: Str, reason: Str),

    @{ msg: "unexpected argument {value:?}" }
    Unexpected(value: Str),

    @{ msg: "help requested" }
    Help(text: Str),

    @{ msg: "version requested" }
    Version(text: Str),
}
```

`cli.parse` reports `--help` and `--version` as `Help` and `Version`, carrying the text to print, so a program can handle them itself; `parse_or_exit` prints them and exits with code 0.

## Testing

Parsing is pure with `parse_from`:

```tsootr
test "user create takes an email and an admin flag" {
    val cmd = expect_ok(cli.parse_from<Command>(["user", "create", "ada@example.com", "--admin"]));
    expect_eq(cmd, Command.User(.Create(CreateUser { email: "ada@example.com", admin: true })));
}

test "a typo gets a suggestion" {
    expect_err(cli.parse_from<Command>(["usr"]), .UnknownCommand(name: "usr", hint: "; did you mean \"user\"?"));
}
```

The command functions themselves are tested like any other code, with fakes for the capabilities they use ([testing](testing.md#fakes)). `expect_snapshot(cli.help<Command>())` keeps the help text under review ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [config](config.md) for settings from files and the environment.
- [secret](secret.md) for values that must not be shown.
- [term](term.md) for coloured output, tables and prompts.
- [os](os.md) for `env.args()` and exit codes.
- [21](https://github.com/tsootr/book/blob/main/21-project-log-analyzer.md) for a complete command-line tool, built step by step.

## Design rationale

- **The command line is a type.** Subcommands are variant cases and options are fields, so `match` checks that every command is handled, and a typo in an option name is a compile error in the program rather than an argument that is silently ignored.
- **Doc comments become help.** The text a reader sees in the code is the text a user sees in `--help`, so the two can't drift apart.
- **Completion scripts are complete in themselves.** A script that asks the program at each press of the Tab key is as slow as the start of the program, and runs it when the user only wanted to type.
- **Admin commands in the service binary.** Maintenance commands share the service's types, configuration and database code, so they can't fall out of date with it.
