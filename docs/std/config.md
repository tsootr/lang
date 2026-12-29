# Configuration: `std/config`

Loading typed configuration from a file, environment variables and command-line flags into one struct, checked once at startup. A missing or invalid setting stops the program with a message naming the setting, instead of failing later in the middle of a request.

```tsootr
import std/config;
```

```tsootr
import std/testing.{MapEnv};

@derive(Show, Debug)
enum LogLevel { Debug, Info, Warn }

@derive(Config, Debug)
struct DbSettings {
    @config(default: 10) pool: Int,
}

@derive(Config, Debug)
struct AppConfig {
    @config(env: "PORT", default: 8080)        port: Int,
    @config(env: "DATABASE_URL", secret)       database_url: Str,
    @config(default: 30s)                      request_timeout: Duration,
    @config(flag: "verbose")                   verbose: Bool = false,
    log_level: LogLevel = .Info,
    allowed_origins: List<Str> = [],
    db: DbSettings,                            // a nested section: [db] in the file, DB_* in the environment
}

println(config.load<AppConfig>() catch { e => "{e}" });   // the environment of doc examples is empty
val env = MapEnv.new(vars: ["DATABASE_URL": "postgres://db/shop", "DB_POOL": "20"], args: ["--verbose"]);
using Env = env {
    val cfg = try config.load<AppConfig>();
    println("{cfg.port} {cfg.db.pool} {cfg.request_timeout} {cfg.verbose}");
    println("{cfg:?}".contains("postgres://"));             // the secret is redacted
}
// Output:
// missing required setting database_url (set DATABASE_URL or --database-url)
// 8080 20 30s true
// false
```

A service calls `config.load<AppConfig>(file: "app.toml")` at the start of `main`, so a bad setting stops it before it serves anything.

Guide: [14 — Configuration](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#configuration).

Flags here set the fields of one struct. For a program with subcommands (`shop serve`, `shop user create …`), parse the command line with [cli](cli.md) and include the configuration struct with `@cli(flatten)`: it keeps every source below.

## Sources and precedence

`config.load` reads, in increasing order of priority:

1. the defaults in the struct;
2. the file, if given: TOML, YAML, JSON or JSON5, chosen by extension (`.toml`, `.yaml` or `.yml`, `.json`, `.json5`);
3. environment variables;
4. command-line flags (`--port 9000`, `--verbose`).

A later source overrides an earlier one, setting by setting.

| Signature | Description |
|---|---|
| `config.load<T: Config>(file: Path) -> T fails ConfigError with Env, Fs` | all four sources; a missing file is an error |
| `config.load<T: Config>() -> T fails ConfigError with Env` | defaults, environment and flags only |
| `config.load_optional<T: Config>(file: Path) -> T fails ConfigError with Env, Fs` | like `load`, but a missing file is skipped |
| `config.from_str<T: Config>(text: Str, format: Format) -> T fails ConfigError` | parse given text; useful in tests. `enum Format { Toml, Yaml, Json, Json5 }` |
| `config.help<T: Config>() -> Str` | a help text listing every setting, its source names, type and default |

## The `Config` derive

Field types can be any type that implements `Parse` (numbers, `Bool`, `Str`, `Duration`, `Path`, `IpAddr`, enums without data), `List<T>` (comma-separated in the environment), `Option<T>`, or another `@derive(Config)` struct for a section.

| Attribute (on a field) | Effect |
|---|---|
| `config: (env: "NAME")` | the environment variable (default: the field path in upper case, `DB_HOST` for `db.host`) |
| `config: (flag: "name")` | the command-line flag (default: the field path in kebab case, `--db-host`) |
| `config: (key: "name")` | the key in the file (default: the field name) |
| `config: (default: value)` | the default; a field with neither a default nor an `Option` type is required |
| `config: (secret)` | redacted as `"***"` in `Show`, `Debug`, logs and `config.help` |
| `config: (validate: c)` | a [contract](https://github.com/tsootr/book/blob/main/16-contracts.md) the value must satisfy: `config: (validate: positive)` |

On the type: `@config(env_prefix: "MYAPP_")` adds a prefix to every environment variable.

## Errors

All problems are collected and reported together, not one at a time:

```tsootr fragment
// declared in std/config
@derive(Error, Debug)
enum ConfigError {
    @{ msg: "missing required setting {name} (set {env} or --{flag})" }
    Missing(name: Str, env: Str, flag: Str),

    @{ msg: "invalid value for {name} from {origin}: {reason}" }
    Invalid(name: Str, origin: Str, reason: Str),

    @{ msg: "cannot read {path}: {cause}", source: cause }
    File(path: Path, cause: FsError),

    @{ msg: "syntax error in {path} at line {line}: {reason}" }
    Syntax(path: Path, line: Int, reason: Str),

    @{ msg: "{count} configuration errors:\n{details}" }
    Several(count: Int, details: Str),
}
```

## Testing

Configuration reads go through `Env` and `Fs`, so tests provide them:

```tsootr
test "PORT overrides the default" {
    using Env = MapEnv.new(vars: ["PORT": "9000", "DATABASE_URL": "postgres://test"]) {
        val cfg = try config.load<AppConfig>();
        expect_eq(cfg.port, 9000);
    }
}
```

## See also

- [toml](toml.md), [yaml](yaml.md) and [json](json.md) for the file formats.
- [cli](cli.md) for programs with subcommands.
- [os](os.md) for reading single environment variables, and [contracts](https://github.com/tsootr/lang/blob/main/docs/reference/contracts.md) for `validate`.

## Design rationale

- **Checked once, at startup.** A setting that is read when first needed fails in the middle of a request, perhaps days after a deploy. Loading everything into a struct at startup makes a bad configuration stop the deploy instead.
- **All errors at once.** Reporting every missing or invalid setting together saves a round of fix-and-retry for each one.
- **Secrets are marked in the type.** A field marked `secret` is redacted wherever the configuration is shown or logged, so printing the configuration for debugging is safe.
- **Reads go through `Env` and `Fs`.** Tests provide the environment and files they need, and no test depends on the machine it runs on.
