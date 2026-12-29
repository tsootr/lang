# Databases: `std/sql`

A database interface with a connection pool, transactions and migrations, plus four drivers: `std/sql/postgres`, `std/sql/mysql`, `std/sql/mariadb` and `std/sql/sqlite`. Code written against `Db` works with all of them. The SQL inside the queries is sent as you wrote it, so it must be SQL that your database understands ([MySQL and MariaDB](#mysql-and-mariadb)).

```tsootr
import std/sql;
import std/sql.{Db, Tx, Row, SqlTemplate};
import std/sql/postgres;
```

```tsootr
import std/sql/sqlite;

@derive(Row, Data, Debug)
struct User { id: Int, email: Str, name: Str }

fn find_by_email(db: Db, email: Str) -> Option<User> fails sql.Error {
    try db.query_opt<User>(sql"SELECT id, email, name FROM users WHERE email = {email}")
}

fn sample_db() -> Db fails sql.Error with Fs {
    val db = try sqlite.open(":memory:");
    _ = try db.execute(sql"CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT UNIQUE, name TEXT)");
    _ = try db.execute(sql"INSERT INTO users (email, name) VALUES ('ada@example.com', 'Ada')");
    _ = try db.execute(sql"CREATE TABLE accounts (id INTEGER PRIMARY KEY, balance INTEGER)");
    _ = try db.execute(sql"INSERT INTO accounts (id, balance) VALUES (1, 5000), (2, 0)");
    db
}

val db = try sample_db();
println("{(try find_by_email(db, "ada@example.com")):?}");
println("{(try find_by_email(db, "bob@example.com")):?}");
// Output:
// some(User { id: 1, email: "ada@example.com", name: "Ada" })
// none
```

The examples use an in-memory SQLite database so they can run anywhere; with `postgres.connect(url)` the same functions run on PostgreSQL.

Guide: [14 — SQL](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#sql).

## Queries are templates, never strings

A query is written as a `sql"…"` **template literal**. Each `{value}` becomes a bound parameter sent separately from the query text, so user input can never change the query: SQL injection is impossible by construction. Every query function takes a `SqlTemplate`, and passing a plain `Str` is a compile error.

| Template feature | Example |
|---|---|
| a value | `sql"… WHERE id = {id}"` |
| a list, for `IN` | `sql"… WHERE id IN {ids}"` with `ids: List<Int>` expands to `($1, $2, …)` |
| an identifier (table or column name chosen at run time) | `sql"SELECT * FROM {sql.ident(table)}"`; checked against `[A-Za-z_][A-Za-z0-9_]*` |
| a fragment | `val filter = sql"AND active"; sql"SELECT … WHERE org = {org} {filter}"` |
| raw text (rarely needed) | `sql.raw(text)` is flagged by the lint `raw-sql` |

With `tsootr build --check-sql`, the compiler checks every query against the database schema (from a dev database or a schema file): table and column names, parameter types and result types ([CLI](https://github.com/tsootr/lang/blob/main/docs/reference/tool.md)).

## Connecting

| Signature | Description |
|---|---|
| `postgres.connect(url: Str) -> Db fails sql.Error with Net` | `"postgres://user:pass@host:5432/db?sslmode=require"`; opens a pool |
| `postgres.connect_with(url: Str, opts: PoolOptions) -> Db fails sql.Error with Net` | the same, with pool options |
| `mysql.connect(url: Str) -> Db fails sql.Error with Net` | `"mysql://user:pass@host:3306/db?sslmode=require"`; MySQL 8.4 or later. Also `connect_with` |
| `mariadb.connect(url: Str) -> Db fails sql.Error with Net` | `"mariadb://user:pass@host:3306/db?sslmode=require"`; MariaDB 10.11 or later. Also `connect_with` |
| `sqlite.open(path: Path) -> Db fails sql.Error with Fs` | `":memory:"` for an in-memory database |
| `PoolOptions { max: Int = 10, min_idle: Int = 0, acquire_timeout: Duration = 5s, idle_timeout: Duration = 10m }` | connections at most; kept open when idle; how long a query waits for a free connection (`PoolTimeout` after); when an idle connection is closed |

A `Db` is a handle to the pool: `db.copy()` is cheap and shares the pool, and it is `Send`, so every request task can use it. Connections are taken from the pool for each query and returned automatically.

## `Db` methods

| Signature | Description |
|---|---|
| `fn query<T: Row>(self, q: SqlTemplate) -> List<T> fails sql.Error` | every row |
| `fn query_one<T: Row>(self, q: SqlTemplate) -> T fails sql.Error` | exactly one row; fails with `.NotFound` or `.TooManyRows` |
| `fn query_opt<T: Row>(self, q: SqlTemplate) -> Option<T> fails sql.Error` | zero or one row |
| `fn query_scalar<T: Column>(self, q: SqlTemplate) -> T fails sql.Error` | one value: `SELECT count(*) …` |
| `fn query_stream<T: Row>(self, q: SqlTemplate) -> Iter<T> fails sql.Error` | rows one at a time, for large results |
| `fn execute(self, q: SqlTemplate) -> Int fails sql.Error` | `INSERT`/`UPDATE`/`DELETE`; returns the number of rows affected |
| `fn begin(self) -> Tx fails sql.Error` | starts a transaction |
| `fn transaction<R>(self, f: fn(Tx) -> R fails E) -> R fails E, sql.Error` | runs `f` in a transaction: commits if it returns, rolls back if it fails or panics, retries on serialisation failures |
| `fn ping(self) -> () fails sql.Error` | for health checks |

All methods need `Net` (or `Fs` for SQLite) through the capability the `Db` was created with.

## Transactions: `Tx`

A `Tx` has the same query methods as `Db`, all running on one connection inside the transaction. It is a resource: **if it is dropped without `commit()`, it rolls back**, so an early `return` or a failure can never leave a half-done change.

```tsootr
fn transfer(db: Db, from: Int, to: Int, cents: Int) -> () fails sql.Error {
    val tx = try db.begin();
    try tx.execute(sql"UPDATE accounts SET balance = balance - {cents} WHERE id = {from}");
    try tx.execute(sql"UPDATE accounts SET balance = balance + {cents} WHERE id = {to}");
    try tx.commit();
}

val db = try sample_db();
try transfer(db, from: 1, to: 2, cents: 1250);
println(try db.query<(Int, Int)>(sql"SELECT id, balance FROM accounts ORDER BY id"));
// Output: [(1, 3750), (2, 1250)]
```

| Signature | Description |
|---|---|
| `fn commit(own self) -> () fails sql.Error` | makes the changes permanent and ends the transaction |
| `fn rollback(own self) -> () fails sql.Error` | explicit rollback; dropping does the same |
| `fn savepoint(mut self) -> Savepoint fails sql.Error` | a nested transaction with the same drop rule |

## Mapping rows: `@derive(Row)`

`@derive(Row)` maps the columns of a result to struct fields **by name**. A missing column or a type mismatch is a `sql.Error.Mapping` naming the column, or a compile error with `--check-sql`.

| Attribute (on a field) | Effect |
|---|---|
| `sql: (column: "x")` | read column `x` |
| `sql: (flatten)` | fill a nested struct from the same row |
| `sql: (json)` | decode a JSON column into the field type |

| Tsootr type | PostgreSQL | MySQL | MariaDB | SQLite |
|---|---|---|---|---|
| `Int`, `Int32` | `bigint`, `integer` | `bigint`, `int` | `bigint`, `int` | `INTEGER` |
| `Float` | `double precision` | `double` | `double` | `REAL` |
| `Decimal` | `numeric` | `decimal(p, s)` | `decimal(p, s)` | `TEXT` |
| `Bool` | `boolean` | `tinyint(1)` | `tinyint(1)` | `INTEGER` |
| `Str` | `text`, `varchar` | `varchar(n)`, `text` | `varchar(n)`, `text` | `TEXT` |
| `Bytes` | `bytea` | `varbinary(n)`, `blob` | `varbinary(n)`, `blob` | `BLOB` |
| `Time` | `timestamptz` | `datetime(6)`, in UTC | `datetime(6)`, in UTC | `TEXT` (RFC 3339) |
| `Date` | `date` | `date` | `date` | `TEXT` |
| [`Uuid`](uuid.md) | `uuid` | `binary(16)` | `uuid` | `TEXT` |
| `Json` (the dynamic value) or a `@derive(Data)` type with `sql: (json)` | `jsonb` | `json` | `json` (stored as text) | `TEXT` |
| `Option<T>` | nullable column | nullable column | nullable column | nullable column |
| `@repr(Int)` enum / enum without data | `integer` / `text` | `int` / `varchar(n)` | `int` / `varchar(n)` | `INTEGER` / `TEXT` |

On MySQL and MariaDB, use `datetime(6)` for a `Time`, not `timestamp`: a MySQL `timestamp` can't hold dates after January 2038.

## MySQL and MariaDB

The two servers are related but not interchangeable, so each has its own module. Connecting to a MariaDB server with `mysql`, or the reverse, fails with `Connect`, and the message names the right module.

### What the drivers take care of

The drivers configure each connection so that `Db` behaves as it does with the other databases:

- **`execute` counts the rows that matched**, even if an `UPDATE` wrote the value that was already there. By default these servers count only the rows whose values changed, and code such as `guard n == 1 else { fail .NotFound(id); }` would report an existing row as missing.
- **Strict mode is on**: a value that doesn't fit its column is an error, not cut short.
- **Times are in UTC**, and text is sent as `utf8mb4`, which covers all of Unicode.
- **One statement per query**, and the server can't ask the client for local files (`LOAD DATA LOCAL` is off).
- **Transactions fail as a whole.** After a lock timeout, the server undoes only the statement that was waiting; the driver rolls back the transaction. `db.transaction` runs `f` again after a deadlock.

### What to know when writing the SQL

| | MySQL | MariaDB |
|---|---|---|
| the id generated by an `INSERT` | `mysql.insert_id` | `mariadb.insert_id`, or `INSERT … RETURNING id` |
| `UPDATE … RETURNING` | not available | from version 13.0 |
| insert, or update if the key exists | `INSERT … ON DUPLICATE KEY UPDATE …` | the same |
| default isolation of a transaction | repeatable read (PostgreSQL: read committed) | the same |
| default character set | `utf8mb4` | `utf8mb4` from version 11.6; before that `latin1`, which can't store all of Unicode: write `CHARACTER SET utf8mb4` when you create the database |

**Text comparison ignores case and accents by default.** `WHERE name = 'jose'` also finds `José`, and a unique column refuses `ada@example.com` if `Ada@example.com` exists. PostgreSQL and SQLite treat these as different. For exact comparison, give the column a binary collation: `code varchar(20) COLLATE utf8mb4_bin`.

| Signature | Description |
|---|---|
| `mysql.insert_id(db: Db, q: SqlTemplate) -> Int fails sql.Error`, `mariadb.insert_id(…)` | runs an `INSERT` and returns the `AUTO_INCREMENT` id it generated; also accepts a `Tx`. For several rows, the id of the first. Fails with `.NotFound` if no id was generated |

```tsootr no_run
import std/sql/mysql;

fn add_user(db: Db, email: Str, name: Str) -> Int fails sql.Error =>
    try mysql.insert_id(db, sql"INSERT INTO users (email, name) VALUES ({email}, {name})");
```

Don't run the `INSERT` and `SELECT LAST_INSERT_ID()` as two queries on a `Db`: they may use different connections of the pool, and the second would return the wrong id.

## Migrations

Migrations are SQL files in `migrations/`, named `0001_create_users.sql`, `0002_add_email_index.sql`, …, applied in order and recorded in a `_migrations` table.

| Signature | Description |
|---|---|
| `sql.migrate(db: Db, dir: Path = "migrations") -> List<Str> fails sql.Error, FsError with Fs` | applies the pending migrations, returns their names |
| `sql.embedded_migrations()` | the files of `migrations/`, embedded in the binary at compile time; pass instead of `dir` |

From the command line (*planned*): `tsootr db migrate`, `tsootr db new <name>`, `tsootr db status` ([CLI](https://github.com/tsootr/lang/blob/main/docs/reference/tool.md)).

**On MySQL and MariaDB, a failed migration can leave part of its changes behind.** Statements such as `CREATE TABLE` and `ALTER TABLE` commit at once on these servers and can't be rolled back. Put one schema change in each file, so there is no "half done". For these two databases, `_migrations` records each file before it runs and marks it complete afterwards. If a file stops partway, the next `sql.migrate` fails and names it instead of running it a second time: repair the schema by hand, then mark the file with `tsootr db migrate --resolved <name>`.

## Errors

```tsootr fragment
// declared in std/sql
@derive(Error, Debug)
enum Error {                                     // sql.Error
    @{ msg: "no row found" }
    NotFound,

    @{ msg: "expected one row, got {count}" }
    TooManyRows(count: Int),

    @{ msg: "unique constraint {constraint} violated" }
    UniqueViolation(constraint: Str),

    @{ msg: "foreign key constraint {constraint} violated" }
    ForeignKeyViolation(constraint: Str),

    @{ msg: "cannot map column {column}: {reason}" }
    Mapping(column: Str, reason: Str),

    @{ msg: "could not connect to the database: {reason}" }
    Connect(reason: Str),

    @{ msg: "timed out waiting for a connection" }
    PoolTimeout,

    @{ msg: "database error {code}: {message}" }
    Database(code: Str, message: Str),
}
```

The variants are the same for every database. `constraint` is the name of the constraint, or of the key on MySQL and MariaDB (`email`, without the table name that MySQL puts in front). `Database.code` is the server's own code: `"42601"` for a syntax error on PostgreSQL, `"1064"` on MySQL and MariaDB.

`UniqueViolation` makes "already exists" easy to report without checking first:

```tsootr
@derive(Error, Debug)
enum UserError {
    @{ msg: "{email} is already registered" }
    Duplicate(email: Str),

    @{ msg: "database error", source: cause }
    Db(cause: sql.Error),
}

fn register(db: Db, email: Str) -> () fails UserError {
    _ = db.execute(sql"INSERT INTO users (email, name) VALUES ({email}, '')") catch {
        .UniqueViolation(_) => fail UserError.Duplicate(email: email),
        e => fail UserError.Db(cause: e),
    };
}

val db = try sample_db();
register(db, "ada@example.com") catch { e => println(e) };
// Output: ada@example.com is already registered
```

## Testing

| Option | Use |
|---|---|
| `sqlite.open(":memory:")` | fast tests of code that sticks to standard SQL. It doesn't show how another server compares text, or run syntax such as `ON DUPLICATE KEY UPDATE` |
| `testing.postgres()`, `testing.mysql()`, `testing.mariadb()` | a real, throwaway server in a container, dropped at the end of the test ([testing](testing.md#throwaway-services)) |
| a capability trait over the repository | the usual choice for handler tests: fake the repository, not the database ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#user-defined-capabilities-dependency-injection)) |

## See also

- [14](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#sql) for a service built on it.
- [redis](redis.md) for caching query results.
- [math](math.md#decimal) for `numeric` columns, and [uuid](uuid.md) for `uuid` columns.
- [testing](testing.md#throwaway-services) for throwaway database servers.

## Design rationale

- **Queries are templates.** A query built by joining strings is one forgotten escape away from SQL injection. `sql"…"` sends every interpolated value as a parameter, and a plain `Str` isn't accepted where a query is expected.
- **One interface, several drivers.** Code written against `Db` runs on each supported database; the SQL itself is sent as written, because hiding the differences between databases would hide their behaviour too.
- **Transactions roll back unless committed.** A `Tx` dropped without `commit()` rolls back, so an early return or a failure can't leave half a change.
- **Errors by meaning.** `UniqueViolation` and `ForeignKeyViolation` are the same on every database, so "already exists" is handled without parsing server messages.
