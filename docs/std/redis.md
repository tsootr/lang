# Redis: `std/redis`

A client for Redis, the in-memory data server that web services use for caching, rate limiting, sessions, queues, pub/sub and locks. It works unchanged with every server that speaks the same protocol (RESP): **Valkey**, KeyDB, Dragonfly, and managed services such as Amazon ElastiCache, Google Memorystore, Azure Cache and Upstash.

```tsootr
import std/redis;
import std/redis.{Redis};
```

Needs `Net`, except the in-memory implementation that the examples below use (`Redis.in_memory()`, see [Testing](#testing)).

```tsootr
@derive(Data)
struct Product { id: Int, name: Str }

fn load_product(id: Int) -> Product with Stdio {     // stands for a database query
    println("loading {id}");
    Product { id: id, name: "Desk lamp" }
}

fn product(r: Redis, id: Int) -> Product fails redis.Error with Stdio {
    // From the cache if present; otherwise loaded, then cached for 10 minutes.
    try r.cached<Product>("product:{id}", ttl: 10m, fn() => load_product(id))
}

val r = Redis.in_memory();
println((try product(r, 7)).name);
println((try product(r, 7)).name);                   // from the cache
// Output:
// loading 7
// Desk lamp
// Desk lamp
```

In a service, the closure runs the query: `fn() => db.query_one<Product>(sql"SELECT * FROM products WHERE id = {id}")` ([sql](sql.md)).

Guide: [14 — Caching with Redis](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#caching-with-redis). Complete example: [cache.tsr](https://github.com/tsootr/examples/blob/main/redis/cache.tsr).

## Connecting

| Signature | Description |
|---|---|
| `redis.connect(url: Str) -> Redis fails redis.Error with Net` | opens a connection pool |
| `redis.connect_with(url: Str, opts: RedisOptions) -> Redis fails redis.Error with Net` | the same, with the options below |
| `redis.cluster(urls: List<Str>, opts: RedisOptions = RedisOptions {}) -> Redis fails redis.Error with Net` | a Redis Cluster; keys are routed to the right node, and redirects are followed automatically |
| `fn with_prefix(self, prefix: Str) -> Redis` | every key is prefixed: `r.with_prefix("billing:")` lets several services share one server |
| `fn ping(self) -> () fails redis.Error` | for health checks |

| URL | Meaning |
|---|---|
| `redis://user:pass@host:6379/0` | plain connection; `/0` is the logical database |
| `rediss://host:6380` | TLS ([tls](tls.md)) |
| `redis+sentinel://host:26379/mymaster` | asks Sentinel for the current primary, and follows failovers |

| `RedisOptions` field | Default | Meaning |
|---|---|---|
| `max` | `10` | connections in the pool |
| `connect_timeout` | `5s` | for opening a connection |
| `command_timeout` | `2s` | a command that takes longer fails with `Timeout` |
| `read_from_replicas` | `false` | in a cluster, send read-only commands to replicas |

A `Redis` is a handle to the pool, like `Db` ([sql](sql.md#connecting)): it is `Copy` and `Send`, and copies share the pool. Connections are taken for each command and returned automatically, and broken connections are replaced.

## Keys and values

Values are `Str`, `Bytes` or `Int`. For structured values, the `…_data` methods store any `@derive(Data)` type as JSON ([json](json.md#the-data-derive)).

| Signature | Description |
|---|---|
| `fn get(self, key: Str) -> Option<Str> fails redis.Error` | also `get_bytes`, `get_int` |
| `fn get_data<T: Data>(self, key: Str) -> Option<T> fails redis.Error` | decodes JSON; a value that doesn't decode fails with `Decode` |
| `fn set(self, key: Str, value: V, ttl: Option<Duration> = none, when: When = .Always) -> Bool fails redis.Error` | `V` is `Str`, `Bytes` or `Int`; returns whether the value was written |
| `fn set_data<T: Data>(self, key: Str, value: T, ttl: Option<Duration> = none) -> () fails redis.Error` | stores `value` as JSON; `get_data` reads it back |
| `fn del(self, keys: List<Str>) -> Int fails redis.Error` | the number of keys removed |
| `fn exists(self, key: Str) -> Bool fails redis.Error` | whether the key is set |
| `fn expire(self, key: Str, ttl: Duration) -> Bool fails redis.Error` | `false` if the key doesn't exist |
| `fn ttl(self, key: Str) -> Option<Duration> fails redis.Error` | `none` if the key doesn't exist or never expires |
| `fn incr(self, key: Str) -> Int fails redis.Error` / `fn incr_by(self, key: Str, n: Int) -> Int fails redis.Error` | atomic; a missing key counts as 0 |
| `fn mget(self, keys: List<Str>) -> List<Option<Str>> fails redis.Error` | several values in one round trip, in the order of `keys` |
| `fn mset(self, pairs: Map<Str, Str>) -> () fails redis.Error` | sets several keys in one round trip |
| `fn scan(self, pattern: Str) -> Iter<Str> fails redis.Error` | keys matching a pattern such as `"session:*"`, fetched in batches |

`When` is `.Always`, `.IfAbsent` (only create) or `.IfExists` (only replace). The command that lists all keys at once (`KEYS`) is deliberately absent: it blocks the server while it runs. Use `scan`.

## Hashes

A hash is a small map stored under one key, for objects whose fields are read or updated separately.

| Signature | Description |
|---|---|
| `fn hget(self, key: Str, field: Str) -> Option<Str> fails redis.Error` | one field of a hash |
| `fn hset(self, key: Str, fields: Map<Str, Str>) -> Int fails redis.Error` | the number of new fields |
| `fn hgetall(self, key: Str) -> Map<Str, Str> fails redis.Error` | every field of a hash; empty if the key doesn't exist |
| `fn hdel(self, key: Str, fields: List<Str>) -> Int fails redis.Error` | removes fields; the number removed |
| `fn hincr_by(self, key: Str, field: Str, n: Int) -> Int fails redis.Error` | adds `n` to a numeric field and returns the new value |

## Lists

| Signature | Description |
|---|---|
| `fn lpush(self, key: Str, values: List<Str>) -> Int fails redis.Error` / `rpush` | add at the front or the back; returns the new length |
| `fn lpop(self, key: Str) -> Option<Str> fails redis.Error` / `rpop` | removes and returns the first or last item |
| `fn lrange(self, key: Str, range: Range<Int>) -> List<Str> fails redis.Error` | negative indexes count from the end: `0..=-1` is the whole list |
| `fn blpop(self, keys: List<Str>, timeout: Duration) -> Option<(Str, Str)> fails redis.Error` | waits for an item; `none` after `timeout`. Uses a connection of its own while waiting |

## Sets and sorted sets

| Signature | Description |
|---|---|
| `fn sadd(self, key: Str, members: List<Str>) -> Int fails redis.Error` / `srem` | adds or removes members; the number actually added or removed |
| `fn smembers(self, key: Str) -> Set<Str> fails redis.Error` | every member |
| `fn sismember(self, key: Str, member: Str) -> Bool fails redis.Error` | whether `member` is in the set |
| `fn zadd(self, key: Str, members: Map<Str, Float>) -> Int fails redis.Error` | member → score |
| `fn zincr_by(self, key: Str, member: Str, n: Float) -> Float fails redis.Error` | leaderboards, counters by item |
| `fn zscore(self, key: Str, member: Str) -> Option<Float> fails redis.Error` | the score of a member |
| `fn zrange(self, key: Str, range: Range<Int>, rev: Bool = false) -> List<(Str, Float)> fails redis.Error` | by rank: `zrange("scores", 0..10, rev: true)` is the top 10 |
| `fn zrange_by_score(self, key: Str, min: Float, max: Float) -> List<(Str, Float)> fails redis.Error` | members with scores in `min..=max`, lowest first |
| `fn zrem(self, key: Str, members: List<Str>) -> Int fails redis.Error` | removes members; the number removed |

## Streams

A stream is an append-only log. With a **consumer group**, several workers share the entries, each entry goes to one worker, and entries that were never acknowledged can be picked up again after a crash. This makes streams a simple, durable job queue.

| Signature | Description |
|---|---|
| `fn xadd(self, key: Str, fields: Map<Str, Str>, max_len: Option<Int> = none) -> Str fails redis.Error` | appends; returns the entry id. `max_len` trims old entries |
| `fn xgroup_create(self, key: Str, group: Str) -> () fails redis.Error` | creates the group (and the stream); does nothing if it exists |
| `fn xread_group(self, key: Str, group: Str, consumer: Str, count: Int = 10, block: Duration = 5s) -> List<StreamEntry> fails redis.Error` | new entries for this consumer; an empty list after `block` |
| `fn xack(self, key: Str, group: Str, ids: List<Str>) -> Int fails redis.Error` | marks entries as done |
| `fn xclaim_stale(self, key: Str, group: Str, consumer: Str, idle: Duration) -> List<StreamEntry> fails redis.Error` | takes over entries another consumer left unacknowledged for longer than `idle` |

`StreamEntry` has `id: Str` and `fields: Map<Str, Str>`.

## Other commands

`fn command(self, args: List<Str>) -> Value fails redis.Error` sends any command, for those without a method: `r.command(["OBJECT", "FREQ", "product:1"])`.

```tsootr fragment
// declared in std/redis
variant Value { Nil, Int(Int), Float(Float), Bool(Bool), Str(Str), Bytes(Bytes), List(List<Value>), Map(Map<Str, Value>), Error(Str) }
```

## Pipelines, atomic blocks and scripts

| Signature | Description |
|---|---|
| `fn pipeline(self, f: fn(mut Pipeline) -> ()) -> List<Value> fails redis.Error` | queues the commands `f` adds and sends them in one round trip; other clients' commands may run in between |
| `fn atomic(self, watch: List<Str> = [], f: fn(mut Pipeline) -> ()) -> Option<List<Value>> fails redis.Error` | runs the commands as one transaction (`MULTI`/`EXEC`): no other command runs in between. If a key in `watch` changed since the block started, nothing runs and the result is `none`, so the caller can retry |
| `Script.new(source: Str) -> Script` | a server-side script, in Lua |
| `fn run(self, s: Script, keys: List<Str>, args: List<Str>) -> Value fails redis.Error` | sends only the script's hash, and the full source once if the server doesn't know it yet |

A `Pipeline` has the same command methods as `Redis`, without results: they are collected in the returned list.

```tsootr
val r = Redis.in_memory();
val results = try r.atomic(fn(mut p) {
    p.incr("orders:count");
    p.rpush("orders:recent", ["1042"]);
});
println(results);
// Output: [1, 1]
```

## Pub/sub

| Signature | Description |
|---|---|
| `fn publish(self, channel: Str, message: Str) -> Int fails redis.Error` | the number of subscribers that received it |
| `fn subscribe(self, channels: List<Str>) -> Subscription fails redis.Error` | receives the messages published on these channels |
| `fn psubscribe(self, patterns: List<Str>) -> Subscription fails redis.Error` | channels matching a pattern: `"invalidate:*"` |

A `Subscription` uses a connection of its own, outside the pool. It is iterable over `Message { channel: Str, payload: Str }`, reconnects and resubscribes after a network failure, and unsubscribes when dropped. Messages published while it was disconnected are lost: pub/sub is for notifications (such as "this cache entry changed"), not for work that must not be lost; use streams for that.

```tsootr
val r = Redis.in_memory();
val sub = try r.subscribe(["invalidate"]);
_ = try r.publish("invalidate", "product:7");
for msg in sub {
    println("{msg.channel}: {msg.payload}");         // a service removes the entry from its local cache
    break;
}
// Output: invalidate: product:7
```

## Caching, rate limiting, sessions and locks

### Caching

`fn cached<T: Data>(self, key: Str, ttl: Duration, compute: fn() -> T fails E) -> T fails E, redis.Error`

Returns the cached value if present. Otherwise it calls `compute`, stores the result for `ttl`, and returns it.

- When many requests miss the same key at once, only one of them in the process calls `compute`; the others wait for its result.
- If Redis is unreachable, `compute` is called anyway and the failure is logged, so an outage of the cache slows the service down instead of breaking it. Only a value that can't be decoded fails with `Decode`.
- To invalidate, `r.del([key])`. When other instances keep a local copy, also `publish` the key ([pub/sub](#pubsub)).

### Rate limiting

`redis.RateLimiter.new(r: Redis) -> RateLimiter` counts requests in a sliding window, with the window and limit given by the middleware. Passed to the HTTP middleware, it makes the limit shared by every instance of the service instead of per process:

```tsootr
import std/net/http.{Router};

val r = Redis.in_memory();
val limiter = redis.RateLimiter.new(r);
val router = Router.new()
    .use(http.middleware.rate_limit(per: 1m, max: 100, key: fn(req) => req.remote_addr().ip().to_str(), store: limiter));
```

`fn check(self, key: Str, per: Duration, max: Int) -> Allowed fails redis.Error` is also available directly; `Allowed` has `ok: Bool`, `remaining: Int` and `retry_after: Duration`.

### Sessions

For browser sessions, pass `redis.SessionStore.new(r)` to the HTTP sessions middleware: it handles the cookie, the id, renewal and expiry ([http](http.md#sessions)). To manage sessions yourself (for an API, for example), store each one with `set_data` under a random key, with a TTL, and refresh the TTL with `expire` on each request:

```tsootr
import std/crypto/token;

@derive(Data)
struct ApiSession { user_id: Int }

val r = Redis.in_memory();
val sid = token.url_safe(32);
try r.set_data("session:{sid}", ApiSession { user_id: 7 }, ttl: some(30d));
println((try r.get_data<ApiSession>("session:{sid}"))?.user_id);
// Output: some(7)
```

### Locks

`fn lock(self, name: Str, ttl: Duration) -> Option<Lock> fails redis.Error` takes a lock that only one holder can have at a time, `none` if someone else holds it. The lock is released when the `Lock` is dropped, at the end of the scope, even on failure or panic. `fn extend(self, ttl: Duration) -> Bool fails redis.Error` keeps it longer.

```tsootr
fn nightly_report(r: Redis, instance: Str) -> () fails redis.Error with Stdio, Clock {
    guard try r.lock("nightly-report", ttl: 10m) is some(lock) else { return; };   // another instance runs it
    println("{instance} builds the report");
    sleep(1m);                                       // the lock is held until `lock` is dropped
}

val r = Redis.in_memory();
scope {
    spawn nightly_report(r, "web-1");
    spawn nightly_report(r, "web-2");
}
// Output: web-1 builds the report
```

> **A Redis lock is for efficiency, not for correctness.** If the holder pauses longer than `ttl` (a long garbage-collection pause on another system, a network partition), the lock expires and a second holder can start. Use it to avoid duplicate work. When running twice would corrupt data, protect the data itself: a database transaction or a unique constraint.

## Observability

Every command is a span in [log](log.md) with the command name and the key, never the value. When `Metrics` is provided, `redis_commands_total` (by command and result) and `redis_command_seconds` are recorded, and `redis_pool_in_use` shows pool pressure ([metrics](metrics.md)).

## Errors

```tsootr fragment
// declared in std/redis
@derive(Error, Debug)
variant Error {                                         // redis.Error
    @{ msg: "cannot connect to Redis at {addr}: {cause}", source: cause }
    Connection(addr: Str, cause: NetError),

    @{ msg: "Redis command timed out after {after}" }
    Timeout(after: Duration),

    @{ msg: "no Redis connection available in the pool" }
    PoolTimeout,

    @{ msg: "Redis error {kind}: {message}" }
    Server(kind: Str, message: Str),             // "WRONGTYPE", "OOM", "NOPERM", …

    @{ msg: "cached value is invalid: {cause}", source: cause }
    Decode(cause: json.DecodeError),

    @{ msg: "{command} is not supported by the in-memory Redis" }
    Unsupported(command: Str),
}
```

## Testing

| Option | Use |
|---|---|
| `Redis.in_memory() -> Redis` | an implementation inside the test process: keys, hashes, lists, sets, sorted sets, streams and consumer groups, TTLs, pub/sub, pipelines and atomic blocks. Only scripts fail with `Unsupported`. Expiry follows the `Clock` capability, so `FakeClock.advance(…)` expires keys without waiting |
| `testing.redis() -> Redis` | a real, throwaway server in a container, with a fresh database for each test ([testing](testing.md#throwaway-services)) |

```tsootr
import std/testing.{FakeClock};

test "cached values expire" {
    val clock = FakeClock.epoch();
    using Clock = clock {
        val r = Redis.in_memory();
        try r.set("k", "v", ttl: some(1m));
        clock.advance(61s);
        expect_eq(try r.get("k"), none);
    }
}
```

## See also

[sql](sql.md) for the database behind the cache, [http](http.md#middleware) for rate limiting, [task](task.md) for in-process channels, [collections](collections.md) for `LruCache`, an in-process cache.

## Design rationale

- **One client for every compatible server.** Valkey, KeyDB, Dragonfly and managed services speak the same protocol, so the client names the protocol, not a vendor.
- **The cache never breaks the service.** `cached` falls back to computing the value when Redis is unreachable and logs the failure: an outage makes the service slower, not unavailable.
- **Helpers for the common patterns.** Caching, rate limiting, sessions and locks are easy to get subtly wrong with raw commands (races between read and write, locks that outlive their holder); each has one tested implementation.
- **An in-memory implementation for tests.** Most code that uses Redis can be tested without a server; TTLs follow the fake clock, so expiry is tested without waiting.
