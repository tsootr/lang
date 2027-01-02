# HTTP: `std/net/http`

An HTTP server with a router and middleware, real-time connections ([Server-Sent Events](#server-sent-events) and [WebSockets](#websockets)), an HTTP client, and a test client. HTTP/1.1 is supported, and HTTPS through [tls](tls.md). HTTP/2 and HTTP/3 are *planned*.

```tsootr
import std/net/http;
import std/net/http.{Server, Router, Request, Response, Status, Next, Client, TestClient};
```

The examples on this page use the types of [fixtures/http.tsr](fixtures/http.tsr): a `Todos` capability with an in-memory implementation `MemTodos`, an `ApiError` type, and the chat and order types of the later sections.

```tsootr
fn routes() -> Router with Todos {
    Router.new()
        .get("/health", fn(_) => Response.text(Status.Ok, "ok"))
        .get("/todos/:id", get_todo)
        .post("/todos", create_todo)
        .use(http.middleware.request_id())
        .use(http.middleware.access_log())
}

fn get_todo(req: Request) -> Response fails ApiError, BadRequest with Todos {
    val id = try req.param_int("id");
    val todo = Todos.find(id) ?? fail ApiError.NotFound(id: id);
    Response.json(todo)
}

fn create_todo(req: Request) -> Response fails BadRequest with Todos {
    val input = try req.json<NewTodo>();
    Response.json(Todos.add(input.title), status: Status.Created)
}

using Todos = MemTodos.new() {
    val app = TestClient.new(routes());          // calls the router in memory
    println(app.post("/todos", NewTodo { title: "write docs" }).status.code());
    println(app.get("/todos/1").text());
    println(app.get("/todos/2").status.code());
}
// Output:
// 201
// {"id":1,"title":"write docs"}
// 404
```

To serve the same routes on a port, bind a `Server` in `main`:

```tsootr no_run
fn main() -> () fails Error {
    using Todos = MemTodos.new() {
        val server = try Server.bind(":8080");
        try server.serve(routes());
    }
}
```

Guide, with the full error-to-response pattern: [14 — Standard library for web services](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#http-server).

## How requests are handled

- Each request runs in **its own task**, inside a scope that carries the request's deadline and is cancelled when the client disconnects ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)). Everything the handler starts is cancelled with it.
- A **handler** is any function `fn(Request) -> R fails E with C` where `R: IntoResponse` and `E: IntoResponse`. `Response`, `Str`, `()` (an empty `204`) and every `Data` value implement `IntoResponse`; error types with `@derive(Problem)` do too ([08](https://github.com/tsootr/book/blob/main/08-errors.md#http-responses-deriveproblem)).
- A handler without parameters answers requests that it doesn't need to look at: `fn() => "ok"`. In a closure, a single parameter without a type is the `Request`: `fn(req) => req.path()`.
- A handler can also declare up to three **typed inputs** (`Query<T>`, `JsonBody<T>`, `Path<T>`, `Header<T>`, or any type implementing `FromRequest`); the router extracts and validates them before calling the handler, answering `400` with the failing fields when that fails.
- A **panic** in a handler stops only that request: the client gets `500`, the error is logged with a backtrace, and the server keeps running.
- On `SIGTERM` or Ctrl-C the server stops accepting connections and lets in-flight requests finish (graceful shutdown). A second signal, or the end of `shutdown_grace`, cancels them, and `serve` returns.

## `Server`

| Signature | Description |
|---|---|
| `Server.bind(addr: Str, tls: Option<ServerConfig> = none) -> Server fails NetError with Net` | listens on an address such as `":8080"`. With a [`ServerConfig`](tls.md#serverconfig), it speaks [HTTPS](#https) |
| `fn redirect_from(own self, addr: Str) -> Server fails NetError with Net` | also listens on `addr`, without TLS, and sends everybody from there to the HTTPS address. Panics without `tls` |
| `fn serve(own self, own r: Router) -> () fails NetError with Clock, Process, Rand, Stdio` | runs until shutdown, and fails when the system gives no more connections; writes the errors of the server to the standard error stream |
| `fn local_addr(self) -> SocketAddr` | the address the server listens on; the actual port when bound to `:0` |
| `fn max_body(own self, bytes: Int) -> Server` | default 1 MB; larger bodies get `413` |
| `fn request_timeout(own self, d: Duration) -> Server` | default 30s; the deadline of each request scope. A request that takes longer is cancelled and gets `503` |
| `fn idle_timeout(own self, d: Duration) -> Server` | default 60s; how long a connection stays open without a request |
| `fn shutdown_grace(own self, d: Duration) -> Server` | default 30s, overridable with `TSOOTR_SHUTDOWN_GRACE` |

### HTTPS

```tsootr no_run
import std/net/tls.{ServerConfig};

fn main() -> () fails Error {
    val cfg = try ServerConfig.from_pem_files(
        "/etc/letsencrypt/live/shop.example/fullchain.pem",
        "/etc/letsencrypt/live/shop.example/privkey.pem",
    );
    val server = try (try Server.bind(":443", tls: cfg)).redirect_from(":80");
    try server.serve(Router.new().get("/", fn(_) => "hello"));
}
```

- **A server on the internet needs this, or a proxy in front of it that does it.** Without TLS, everybody on the way can read and change what is sent, also passwords and session cookies.
- **New certificates** are loaded with `cfg.reload()`, while the server runs ([tls](tls.md#serverconfig)).
- **Each client agrees on the encryption in the task of its connection,** for at most 10 seconds. One that doesn't is disconnected, without an entry in a log: on the internet, this happens all the time.
- **`redirect_from`** answers every request with `308` and the same address with `https`. It never calls the router. Let's Encrypt follows such a redirect when it checks that the name is yours.
- **`req.is_secure()`** says whether the client is connected with TLS. Behind a proxy, it is about the connection of the proxy.
- **Use one `Server` in a program.** A signal to stop reaches only one of several ([os](os.md#signals)), and the others would go on.

### Connections and invalid requests

For HTTP/1.1, the server follows these rules:

1. A connection serves one request after the other. It ends after the response when the client asks for that with `Connection: close`, when the client uses HTTP/1.0 without `Connection: keep-alive`, or when the server shuts down.
2. The server reads the rest of a body that the handler didn't read, up to `max_body`. When there is more, it closes the connection after the response.
3. The request line and the headers have at most 32 KiB together, and there are at most 100 headers. A longer request line gets `414`, and too many or too long headers get `431`.
4. A request that breaks the rules of HTTP gets `400`. Such a request has, for example, no `Host` header or two of them, a space before the `:` of a header, a header that goes on in the next line, two different values for `Content-Length`, or both `Content-Length` and `Transfer-Encoding`. Another server might read such a request in another way, and an attacker could hide a second request in it.
5. A transfer encoding other than `chunked` gets `501`, and a version other than 1.0 and 1.1 gets `505`.
6. A client that stops in the middle of the request line or the headers gets `408` after `request_timeout`.
7. After each of the responses in rules 3 to 6, the server closes the connection.
8. A client that sends `Expect: 100-continue` gets the `100` when the handler reads the body for the first time.
9. A client that closes the connection, or only its sending side, counts as gone, and its request is cancelled. The server notices this while the handler runs, once the body of the request has arrived.
10. A client that takes nothing of the response for `request_timeout` is disconnected.
11. When the process can't open more connections, the server waits until one ends, and goes on. When the system gives it no connections for another reason, it stops as after a signal, and `serve` fails.

## `Router`

| Signature | Description |
|---|---|
| `Router.new() -> Router` | a router with no routes |
| `fn get(own self, path: Str, h: H) -> Router` | also `post`, `put`, `patch`, `delete`, `head`, `options` |
| `fn route(own self, method: Method, path: Str, h: H) -> Router` | a route for any method, given as a value |
| `fn group(own self, prefix: Str, f: fn(Router) -> Router) -> Router` | routes under a common prefix, with their own middleware |
| `fn use(own self, m: Middleware) -> Router` | applies to every route of this router |
| `fn ws(own self, path: Str, h: H, options: WsOptions = WsOptions {}) -> Router` | a WebSocket endpoint ([below](#websockets)) |
| `fn problem_base(own self, uri: Str) -> Router` | the start of the `type` of [problems](#problems); only for the whole router, not in a `group` |
| `fn fallback(own self, h: H) -> Router` | for unmatched paths (default: `404` problem response) |
| `fn static_files(own self, prefix: Str, dir: Path) -> Router` | serves files, with caching headers |

**Path patterns:** `/users/:id` captures one segment as `id`; `/files/*rest` captures the rest of the path. When several routes match, the most specific wins (literal segments before captures); two equally specific routes are a startup error: the call that adds the second one panics.

1. A capture matches one segment that isn't empty, and `*rest` matches zero or more segments. Both are decoded: `%20` is a space. A `%2F` in a segment doesn't separate segments.
2. `/users` and `/users/` are different paths.
3. A `GET` route also answers `HEAD`, without the body, unless there is a `HEAD` route.
4. When only routes for other methods match the path, the response is `405`, with these methods in `Allow`.

## `Request`

| Signature | Description |
|---|---|
| `fn method(self) -> Method` | `Method.Get`, `Method.Post`, … |
| `fn path(self) -> Str`, `fn uri(self) -> Uri` | the path as the client sent it, without the query string; the full target |
| `fn param(self, name: Str) -> Str fails BadRequest` | a path capture |
| `fn param_int(self, name: Str) -> Int fails BadRequest` | a path capture read as an integer; `400` if it isn't one |
| `fn query(self, name: Str) -> Option<Str>` | one query-string value |
| `fn query_all(self) -> Map<Str, List<Str>>` | every query-string value, by name |
| `fn header(self, name: Str) -> Option<Str>` | case-insensitive |
| `fn headers(self) -> Headers` | every header |
| `fn cookie(self, name: Str) -> Option<Str>` | the value of one cookie sent by the client |
| `fn body(self) -> Bytes fails BadRequest` | the whole body (up to `max_body`) |
| `fn text(self) -> Str fails BadRequest` | the whole body as UTF-8 text |
| `fn json<T: Data>(self) -> T fails BadRequest` | decodes the body; a decode error becomes a `400` naming the field. A `Content-Type` other than `application/json` or one that ends in `+json` gets `415`; without the header, the body counts as JSON |
| `fn form<T: Form>(self) -> T fails BadRequest` | `application/x-www-form-urlencoded` |
| `fn multipart(self) -> Multipart fails BadRequest` | file uploads, streamed: `for part in try req.multipart() { … }` gives each `Part` in order |
| **`Part`** | `name: Str` (the form field), `file_name: Option<Str>`, `content_type: Option<Str>` (sent by the client, not to be trusted), `fn bytes(mut self, max: Int) -> Bytes fails BadRequest` (a part larger than `max` is a `413`), `fn reader(mut self) -> Reader` |
| `fn body_reader(self) -> Reader` | streams large bodies ([io](io.md)) |
| `fn is_secure(self) -> Bool` | whether the client is connected with TLS ([above](#https)). `false` with a `TestClient` |
| `fn remote_addr(self) -> SocketAddr` | the direct peer; behind a proxy use `http.middleware.real_ip()` |
| `fn ext<T>(self) -> Option<T>` | a value stored by middleware (the authenticated user, the request id) |

## `Response`

| Signature | Description |
|---|---|
| `Response.new(status: Status) -> Response` | empty body |
| `Response.status(s: Status) -> Response` | same, reads better in `return Response.status(Status.NotFound)` |
| `Response.text(status: Status, body: Str) -> Response` | `text/plain; charset=utf-8` |
| `Response.json(value: T, status: Status = Status.Ok) -> Response` | `T: Data` |
| `Response.html(body: Html, status: Status = Status.Ok) -> Response` | from an `html"…"` template ([html](html.md)) |
| `Response.html_stream(body: Html) -> Response` | renders and sends in chunks ([html](html.md#the-html-type)) |
| `Response.xml(body: XmlDoc, status: Status = Status.Ok) -> Response` | `application/xml` ([xml](xml.md)) |
| `Response.problem(status: Status, title: Str) -> Response` | an `application/problem+json` body |
| `Response.redirect(to: Str, status: Status = Status.Found) -> Response` | a redirect to `to`; use `Status.SeeOther` after a form post |
| `Response.bytes(body: Bytes, content_type: Str, status: Status = Status.Ok) -> Response` | `Response.bytes(webp, content_type: Output.WebP().mime())` |
| `Response.file(p: Path) -> Response fails FsError with Fs` | streams a file with the right content type |
| `Response.stream(body: Reader) -> Response` | chunked body |
| `Response.stream_with(content_type: Str, f: fn(mut Writer) -> () fails E) -> Response` | `f` writes the body while it is sent, in the request's task: exports and archives without temporary files. A failure after the first bytes ends the response abruptly, so the client sees an incomplete download |
| `Response.sse(f: fn(mut SseStream) -> () fails E) -> Response` | server-sent events ([below](#server-sent-events)) |
| `fn header(own self, name: Str, value: Str) -> Response` | adds a header. A name that isn't allowed, or a line break in the value, panics: otherwise a text from a client could add headers of its own |
| `fn cookie(own self, c: Cookie) -> Response` | `Cookie.new("sid", v).http_only().secure().same_site(.Lax).max_age(7d)` |
| `fn with_status(own self, s: Status) -> Response` | the same response with another status |
| `fn current_status(self) -> Status` | its status, for middleware |
| `fn headers(self) -> Headers` | its headers, for middleware |

The server writes `Date`, `Content-Length`, `Transfer-Encoding` and `Connection` itself.

`Headers` holds names and values in order. Names are the same in upper and lower case.

| Signature | Description |
|---|---|
| `Headers.new() -> Headers` | without headers |
| `fn get(self, name: Str) -> Option<Str>` | the first value |
| `fn get_all(self, name: Str) -> List<Str>` | every value |
| `fn contains(self, name: Str) -> Bool` | whether there is one |
| `fn add(mut self, name: Str, value: Str) -> ()` | one more, also when the name exists |
| `fn set(mut self, name: Str, value: Str) -> ()` | the only one with this name |
| `fn to_list(self) -> List<(Str, Str)>` | all names and values; also `len` and `is_empty` |

### Problems

An error that a handler fails with becomes an `application/problem+json` body (RFC 9457), when it has `@derive(Problem)` ([08](https://github.com/tsootr/book/blob/main/08-errors.md#http-responses-deriveproblem)). The router adds two members that the error doesn't know:

1. `type` is the text given to `problem_base`, followed by the error's code. Nothing is put between them, so the text ends with `/` or `#`. Without `problem_base`, and for a problem without a code such as that of `Response.problem`, `type` is `"about:blank"`.
2. `request_id` is in the answer to an error with a status of `500` or above, and to a panic. The server writes the same id to its log, next to the error. It is the header `X-Request-Id` of the request, if that has at most 128 letters, digits, `-`, `_` and `.` of ASCII. Otherwise it is new: 32 random hexadecimal digits from `Rand` in a server. A `TestClient` counts instead, so that a test gets the same ids each time: the first one is `00000000000000000000000000000001`.

```tsootr
import std/net/http.{Problem, Request, Response, Router, TestClient};

@derive(Error, Problem, Debug)
variant OrderError {
    @{ msg: "no order {id}", status: 404 } Missing(id: Int),
    @{ msg: "the disk is full" } NoSpace,
}

fn show(req: Request) -> Response fails OrderError {
    val id = req.param_int("id") catch 0;
    if id == 1 { fail OrderError.NoSpace; }
    fail OrderError.Missing(id: id);
}

val orders = Router.new().get("/orders/:id", show).problem_base("https://example.com/errors#");
val app = TestClient.new(orders).with_header("X-Request-Id", "7f3a");
println(app.get("/orders/7").text());
println(app.get("/orders/1").text());
// Output:
// {"type":"https://example.com/errors#missing","title":"no order 7","status":404,"code":"missing","id":7}
// {"type":"https://example.com/errors#no_space","title":"internal error","status":500,"code":"no_space","request_id":"7f3a"}
```

## `Status` and `Method`

`Status` is a variant of every registered code (`Status.Ok`, `Status.Created`, `Status.NoContent`, `Status.BadRequest`, `Status.Unauthorized`, `Status.Forbidden`, `Status.NotFound`, `Status.Conflict`, `Status.UnprocessableEntity`, `Status.TooManyRequests`, `Status.InternalServerError`, `Status.ServiceUnavailable`, `Status.GatewayTimeout`, …) with `fn code(self) -> Int`, `Status.from_int(n: Int) -> Option<Status>`, `fn is_success(self) -> Bool`, `is_client_error`, `is_server_error`. `Method` is `Get`, `Head`, `Post`, `Put`, `Patch`, `Delete`, `Options`.

## Middleware

A middleware is a function `fn(Request, Next) -> Response with C`. It can inspect or change the request, call `next.run(req)` to continue, and inspect or change the response:

```tsootr
fn require_api_key(req: Request, next: Next) -> Response with Secrets {
    if req.header("X-Api-Key") != Secrets.api_key() {
        return Response.problem(Status.Unauthorized, "missing or invalid API key");
    }
    next.run(req)
}
```

Built in, under `http.middleware`:

| Function | Description |
|---|---|
| `request_id()` | reads or generates `X-Request-Id`, and adds `request_id` to every log line of the request |
| `access_log()` | one log record per request, with the message `request` and the fields `method`, `path`, `status` and `duration_ms` (plus `request_id` under `request_id()`) |
| `timeout(d: Duration)` | a shorter deadline for these routes |
| `cors(origins: List<Str>)` | answers preflight requests and sets the CORS headers |
| `compress()` | brotli, zstd or gzip, depending on `Accept-Encoding` ([compress](compress.md)) |
| `rate_limit(per: Duration, max: Int, key: fn(Request) -> Str, store: RateLimitStore = MemoryStore.new())` | `429` when exceeded, with `Retry-After`. The default store counts per process; `redis.RateLimiter` shares the count between every instance ([redis](redis.md#rate-limiting)) |
| `real_ip(trusted: List<IpNet>)` | uses `X-Forwarded-For` only from trusted proxies |
| `catch_panic()` | on by default; listed for completeness |
| `metrics()` | request counts and latency histograms ([metrics](metrics.md)) |
| `sessions(store: SessionStore, opts: SessionOptions = SessionOptions {})` | loads and saves the session of each request ([below](#sessions)) |
| `csrf()` | rejects cross-site form submissions ([below](#csrf-protection)) |

## Sessions

A session keeps data about a browser between requests (who is signed in, a cart) on the server. The browser only holds a random session id in a cookie.

```tsootr
@derive(Data, Default)
struct UserSession { user_id: Option<UserId>, cart: List<Sku> }

fn login(form: Form<LoginForm>, mut session: Session<UserSession>) -> Response fails AuthError {
    val user = try check_password(form.email, form.password);
    session.renew();                               // a new id after sign-in
    session.data.user_id = some(user.id);
    Response.redirect("/account", status: Status.SeeOther)
}

val app = Router.new()
    .use(http.middleware.sessions(MemorySessionStore.new(), opts: SessionOptions { ttl: 14d }))
    .post("/login", login);
```

A service with several instances uses `redis.SessionStore.new(r)` instead of `MemorySessionStore`, so every instance sees the same sessions (see the stores below).

`Session<T>` is an extractor: the handler receives the current session, created empty (`T.default()`) if the request has none. Changes to `session.data` are saved after the handler returns, and only if something changed.

| Signature | Description |
|---|---|
| `session.data` | the `T` value, read and written directly |
| `fn renew(mut self) -> ()` | keeps the data under a new id and invalidates the old one. Call it when the user signs in or their privileges change, so an id an attacker planted before sign-in becomes useless |
| `fn destroy(mut self) -> ()` | deletes the session and its cookie: sign-out |
| `fn id(self) -> Str` | for logging; the id is redacted in `Show` |

| `SessionOptions` field | Default | Meaning |
|---|---|---|
| `cookie` | `"sid"` | the cookie name |
| `ttl` | `7d` | how long an unused session lives; each request extends it |
| `secure` | `true` | the cookie is sent over HTTPS only; set `false` only for local development |
| `same_site` | `.Lax` | which cross-site requests carry the cookie |

The cookie is always `HttpOnly`, so page scripts can't read it, and the id is 32 random bytes ([crypto](crypto.md#random-tokens)).

| Store | Description |
|---|---|
| `MemorySessionStore.new()` | in the process: for development and tests; sessions are lost on restart and not shared between instances |
| `redis.SessionStore.new(r: Redis)` | shared by every instance ([redis](redis.md#sessions)) |
| `sql.SessionStore.new(db: Db)` | a `sessions` table; `sql.SessionStore.schema() -> Str` returns the `CREATE TABLE` statement to put in a migration ([sql](sql.md#migrations)) |
| `CookieSessionStore.new(key: SecretKey)` | the data itself, encrypted ([crypto](crypto.md#encryption)), in the cookie: no server storage, but at most about 4 KB, and `destroy` can't revoke a copy that was stolen |

A type implementing `SessionStore` (`load`, `save`, `delete` by id) adds another storage.

## CSRF protection

A cross-site request forgery is a form on another website that posts to yours: the browser sends your user's cookies with it, so without protection the request runs as that user.

`http.middleware.csrf()` rejects, with `403`, every `POST`, `PUT`, `PATCH` and `DELETE` that a browser marks as coming from another site. It uses the `Sec-Fetch-Site` header, and the `Origin` header for older browsers. Pages don't need hidden form fields.

| Parameter | Default | Meaning |
|---|---|---|
| `trusted_origins` | `[]` | other origins allowed to post, such as `"https://admin.example.com"` |
| `token_fallback` | `false` | also accept requests without these headers if they carry a valid token: `csrf_token(req)` returns it for a hidden `<input name="_csrf">`, and requests with neither header nor token are rejected |
| `skip` | `fn(Request) -> Bool` returning `false` | exempts requests, such as webhooks authenticated by a signature |

Requests that carry no cookies (API clients using an `Authorization` header) aren't affected, because a forged request couldn't authenticate.

## Server-Sent Events

Server-Sent Events (SSE) keep a response open and push **text events from the server to the browser**: live dashboards, notifications, progress of a long job. They are plain HTTP, so they pass through proxies and load balancers, and the browser's `EventSource` reconnects by itself after a network drop. Use them whenever data only flows from the server to the client.

```tsootr
fn order_updates(req: Request) -> Response with Orders {
    val since = req.last_event_id();                    // where the browser left off, after a reconnect
    Response.sse(fn(mut stream) {
        for update in Orders.subscribe(since) {
            try stream.send(Event.json(update).id(update.seq.to_str()).name("order"));
        }
    })
}
```

The closure runs **in the request's task**, and the connection stays open as long as it runs. When the client goes away, the task is cancelled: it stops at the next `send` (or whatever the closure is waiting on), `defer` and `Drop` run, and the subscription is cleaned up. Nothing has to poll for disconnection.

| Signature | Description |
|---|---|
| `Response.sse(f: fn(mut SseStream) -> () fails E) -> Response` | streams the events `f` sends; the response ends when `f` returns |
| `Response.sse_from(rx: Receiver<Event>) -> Response` | sends every event received on a channel until it is closed |
| `fn last_event_id(self) -> Option<Str>` | on `Request`: the `Last-Event-ID` header sent by a reconnecting browser |
| **`SseStream`** | what the closure of `Response.sse` writes to |
| `fn send(mut self, own e: Event) -> () fails Closed` | sends one event; fails once the client is gone |
| `fn comment(mut self, text: Str) -> () fails Closed` | a comment line, ignored by browsers |
| `fn keep_alive(mut self, every: Duration) -> ()` | a comment is sent automatically when nothing was sent for this long (default 15s), so proxies don't close an idle connection |
| **`Event`** | one event |
| `Event.text(data: Str) -> Event` / `Event.json(value: T) -> Event` | the event's data; multi-line text is split correctly |
| `fn name(own self, n: Str) -> Event` | the event type, for `addEventListener(n, …)` in the browser |
| `fn id(own self, id: Str) -> Event` | sent back by the browser as `Last-Event-ID` after a reconnect |
| `fn retry(own self, d: Duration) -> Event` | how long the browser waits before reconnecting |
| `fn data(self) -> Str`, `fn event_name(self) -> Option<Str>`, `fn event_id(self) -> Option<Str>` | read an event, on the client side and in tests |

- The per-request deadline (`request_timeout`) doesn't apply to SSE responses. Graceful shutdown ends every stream, and browsers then reconnect to another instance.
- To send the same events to many clients, give each stream a subscriber of a `broadcast` ([sync](sync.md#broadcast)).

## WebSockets

A WebSocket is a **two-way connection**: client and server both send messages whenever they want, for as long as the connection is open. Use it for chat, collaborative editing, games, or any case where the client sends a steady flow of messages too.

```tsootr
fn chat_routes() -> Router with ChatRooms => Router.new().ws("/rooms/:id/ws", chat);

fn chat(req: Request, ws: WebSocket) -> () fails WsError, ChatError with ChatRooms {
    val room = try ChatRooms.join(try req.param("id"));
    val (rx, tx) = ws.split();
    scope {
        spawn {                                         // room → client
            for msg in room.messages() { try tx.send_json(msg); }
        }
        for msg in rx {                                 // client → room
            room.post(try msg.json<ChatMessage>());
        }
    }
}
```

The handler is an ordinary function running in the request's task. Reading and writing at the same time is two tasks in a `scope`, as everywhere else ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)). When the client disconnects, `rx` ends, the scope finishes, and the sending task is cancelled.

### Routes

| Signature | Description |
|---|---|
| `fn ws(own self, path: Str, h: H, options: WsOptions = WsOptions {}) -> Router` | on `Router`: `h` is `fn(Request, WebSocket) -> () fails E with C` |

The router performs the upgrade handshake. Middleware runs **before** it, so authentication, rate limiting and `request_id` work as for any route, and a middleware can refuse the upgrade with a normal response. The `Origin` header is checked against `WsOptions.allowed_origins` (by default, the same host only), which prevents other websites from opening sockets with your users' cookies.

| `WsOptions` field | Default | Meaning |
|---|---|---|
| `max_message` | `1_000_000` | largest message in bytes; larger ones close the connection with `MessageTooBig` |
| `idle_timeout` | `60s` | the connection is closed when nothing is received for this long; pings are sent automatically at half this interval |
| `compression` | `true` | per-message compression when the client supports it |
| `protocols` | `[]` | subprotocols the server accepts; the first one the client also offers is chosen |
| `allowed_origins` | `[]` (same host) | other origins allowed to connect |

### `WebSocket`

| Signature | Description |
|---|---|
| `fn recv(mut self) -> Option<Message> fails WsError` | waits for the next message; `none` once the connection is closed normally |
| `for msg in rx { … }` | `WsReceiver` is iterable; the loop ends on close, and a protocol error fails the loop. On a whole `WebSocket`, use `while (try ws.recv()) is some(msg) { … }`, which leaves `ws` free for sending inside the loop |
| `fn send(mut self, own m: Message) -> () fails WsError` | sends one message |
| `fn send_text(mut self, s: Str) -> () fails WsError` | sends a text message |
| `fn send_json(mut self, value: T) -> () fails WsError` | `T: Data`; sent as a text message |
| `fn send_binary(mut self, b: Bytes) -> () fails WsError` | sends a binary message |
| `fn close(own self, code: CloseCode = .Normal, reason: Str = "") -> () fails WsError` | sends a close message and waits briefly for the client's reply |
| `fn split(own self) -> (WsReceiver, WsSender)` | the reading and writing halves, for use in two tasks |
| `fn protocol(self) -> Option<Str>` | the chosen subprotocol |

`WsReceiver` has `recv` and is iterable. `WsSender` has the `send…` methods and `close`, and it is `Copy`: several tasks can send on the same connection, and messages are never interleaved.

```tsootr fragment
// declared in std/net/http
variant Message { Text(Str), Binary(Bytes) }
```

`fn text(self) -> Option<Str>` and `fn json<T: Data>(self) -> T fails WsError` read a message. Pings and pongs are answered automatically, and messages split into fragments are reassembled before `recv` returns them.

`CloseCode` is `Normal`, `GoingAway`, `ProtocolError`, `Unsupported`, `InvalidData`, `PolicyViolation`, `MessageTooBig`, `InternalError`, or `Custom(Int)` for application codes 4000–4999.

### Lifecycle

| Event | What happens |
|---|---|
| the handler returns | the socket is closed with `Normal` |
| the handler fails | the socket is closed with `InternalError`, and the error is logged |
| the handler panics | the socket is closed with `InternalError`; the panic is logged with a backtrace; other connections are unaffected |
| the client disconnects | `recv` returns `none` (or fails, for an abrupt disconnect), and the handler's scope is cancelled |
| server shutdown | every socket receives `GoingAway`, then its handler is cancelled |

### Broadcasting to many clients

Each connection is its own task, so sending to everyone means giving each task a way to receive what others publish. A [`broadcast`](sync.md#broadcast) does exactly that:

```tsootr
import std/sync.{Publisher, Subscriber};

fn broadcast_routes(publish: Publisher<ChatMessage>, subscribers: Subscriber<ChatMessage>) -> Router =>
    Router.new().ws("/chat", fn[publish, subscribers](_, ws) =>
        broadcast_chat(ws, publish.copy(), subscribers.copy()));   // a new subscription per connection

fn broadcast_chat(ws: WebSocket, publish: Publisher<ChatMessage>, inbox: Subscriber<ChatMessage>) -> () fails WsError {
    val (rx, tx) = ws.split();
    scope {
        spawn { for msg in inbox { try tx.send_json(msg); } }
        for msg in rx {
            val m = try msg.json<ChatMessage>();
            publish.send(m);                            // never waits
        }
    }
}
```

`main` creates the pair once with `broadcast<ChatMessage>()` and passes it to `broadcast_routes`. A subscriber that falls behind skips the oldest messages instead of slowing everyone down.

## Server-Sent Events or WebSockets?

| | Server-Sent Events | WebSockets |
|---|---|---|
| direction | server → client | both ways |
| protocol | plain HTTP response | upgraded connection |
| reconnection | automatic in the browser, with `Last-Event-ID` | write it yourself |
| proxies, HTTP/2 | work as for any response | need upgrade support |
| data | text (JSON) | text or binary |

Prefer SSE unless the client must send a steady flow of messages: it is simpler on both sides and recovers from network drops by itself.

## Typed extraction

```tsootr
@derive(Query, Validate)
struct ListParams {
    page: Int = 1,
    @validate(range: 1..=100) per_page: Int = 20,
    q: Option<Str>,
}

fn list_users(params: Query<ListParams>) -> List<Str> {
    val names = ["ada", "alan", "grace"];
    names.iter()
        .filter(fn(n) => n.contains(params.q ?? ""))
        .skip((params.page - 1) * params.per_page)
        .take(params.per_page)
        .collect()
}

val app = TestClient.new(Router.new().get("/users", list_users));
println(app.get("/users?q=a&per_page=2").text());
println(app.get("/users?per_page=500").status.code());   // fails validation
// Output:
// ["ada","alan"]
// 400
```

| Extractor | Reads |
|---|---|
| `Query<T>` | the query string (`@derive(Query)`) |
| `JsonBody<T>` | the JSON body, in the field `value` |
| `Form<T>` | a form body (`@derive(Form)`) |
| `Path<T>` | path captures into a struct |
| `Header<T>` | a typed header (`Header<Authorization>`) |
| a type implementing `FromRequest` | anything: `impl FromRequest for Auth { type Error = ApiError; fn from_request(req: Request) -> Auth fails ApiError { … } }` |

## HTTP client

```tsootr
import std/testing.{FakeNet};

@derive(Data)
struct Repo { name: Str, stars: Int }

fn fetch_repo(owner: Str, name: Str) -> Repo fails http.Error with Net, Clock {
    val res = try http.Client.default()
        .get("https://api.example.com/repos/{owner}/{name}")
        .header("Accept", "application/json")
        .timeout(5s)
        .send();
    try res.error_for_status();
    try res.json<Repo>()
}

val fake = FakeNet.new().respond("GET https://api.example.com/repos/acme/rocket",
    [Response.json(Repo { name: "rocket", stars: 42 })]);
using Net = fake {
    val repo = try fetch_repo("acme", "rocket");
    println("{repo.name}: {repo.stars} stars");
}
// Output: rocket: 42 stars
```

Doc examples have no network, so this one answers with `FakeNet` ([net](net.md#testing)).

| Signature | Description |
|---|---|
| `Client.default() -> Client` | a new client with a connection pool: 30s timeout, follows up to 10 redirects. A copy is the same client |
| `fn websocket(self, url: Str, headers: Map<Str, Str> = [:], protocols: List<Str> = []) -> WebSocket fails http.Error with Net, Clock` | opens a WebSocket (`ws://` or `wss://`) |
| `Client.builder() -> ClientBuilder` | `.timeout(d)`, `.tls(cfg)` (a [`ClientConfig`](tls.md#clientconfig), for example to trust a private authority), `.max_redirects(n)`, `.max_body(bytes)` (100 MB), `.user_agent(s)`, `.base_url(u)` (goes before each address without `://`), `.build()` |
| `fn get(self, url: Str) -> RequestBuilder` | also `post`, `put`, `patch`, `delete`, `head`; `request(method, url)` for any method |
| **`RequestBuilder`** | an outgoing request being built |
| `fn header(own self, name: Str, value: Str) -> RequestBuilder` | adds a header |
| `fn query(own self, pairs: Map<Str, Str>) -> RequestBuilder` | adds query-string parameters, encoded |
| `fn json(own self, body: T) -> RequestBuilder` | `T: Data` |
| `fn form(own self, body: Map<Str, Str>) -> RequestBuilder` | a form body (`application/x-www-form-urlencoded`) |
| `fn body(own self, b: Bytes) -> RequestBuilder` | a raw body |
| `fn bearer(own self, token: Str) -> RequestBuilder` | `Authorization: Bearer …` |
| `fn timeout(own self, d: Duration) -> RequestBuilder` | a deadline for this request, replacing the client's |
| `fn retry(own self, times: Int) -> RequestBuilder` | retries connection errors and `502`/`503`/`504`, with exponential backoff |
| `fn send(own self) -> ClientResponse fails http.Error with Net, Clock` | sends the request and waits for the status and headers; the body is read afterwards |
| `fn sse(own self) -> Iter<Event> fails http.Error with Net, Clock` | reads a Server-Sent Events stream; reconnects with `Last-Event-ID` after a drop |
| **`ClientResponse`** | the answer; the body is read once, by one of the methods below |
| `fn status(self) -> Status`, `fn header(self, name: Str) -> Option<Str>`, `fn headers(self) -> Headers` | the status; one header; all of them |
| `fn url(self) -> Str` | the address that answered, after all redirects |
| `fn error_for_status(self) -> () fails http.Error with Clock` | fails with `.Status(url, status, body)` for `4xx`/`5xx`, with up to 64 KiB of the body |
| `fn text(own self) -> Str fails http.Error with Clock` | the body as text |
| `fn json<T: Data>(own self) -> T fails http.Error with Clock` | the body decoded as JSON |
| `fn bytes(own self) -> Bytes fails http.Error with Clock`, `fn reader(own self) -> Reader` | the whole body; the body as a stream |

`http.get(url)` and `http.post(url)` are short for `Client.default().get(url)` and `Client.default().post(url)`: a client for one request.

1. **Connections.** Each client keeps its own connections. One that has carried a whole response waits up to 30 seconds for the next request, and up to 8 of them wait for each server. So keep one client for many requests. A `POST` or `PATCH` always gets a new connection: the server may close an old one at any moment, and then nobody knows whether it has read the request.
2. **Time.** The timeout counts from `send`, and covers the redirects, the retries and the reading of the body with `bytes`, `text`, `json` or `error_for_status`. After it, the request fails with `.Timeout`. A `reader` has no limit, neither for the time nor for the size.
3. **Redirects.** `301`, `302`, `303`, `307` and `308` with a `Location` are followed. After a `303`, and after a `301` or `302` for a `POST`, the next request is a `GET` without a body. `Authorization` and `Cookie` aren't sent to another scheme, host or port. A redirect from `https` to `http` is a `.Decode`: the rest would go over the network for everybody to read. More redirects than allowed are a `.Decode`; with `max_redirects(0)`, the redirect is the response.
4. **Retries.** `retry(n)` sends the request up to `n` times more, after 100 ms, 200 ms, 400 ms and so on, up to 10 s. It repeats a `POST` too, so use it only when the server can receive the same request twice. The last response is returned as it is, also a `503`.
5. **Addresses** start with `http://` or `https://`. Characters that can't be in an address are encoded, and the part after `#` isn't sent. An address with a user name, a password or a control character fails with `.Connect`.
6. **`https://`** is never sent without TLS, and the certificate of the server is always checked. If something is wrong with it, the request fails with `.Tls` before anything of it is sent, and `retry` doesn't try again. A client reads the authorities of the computer with its first such request, which is one more reason to keep it.
7. A body larger than `max_body` is a `.Decode`.

```tsootr
val api = http.Client.builder()
    .base_url("https://api.example.com")
    .timeout(10s)
    .build();
val net = FakeNet.new()
    .respond("GET https://api.example.com/items?page=2", [Response.json(["nut", "bolt"])])
    .respond("POST https://api.example.com/items", [Response.status(.Created)]);
using Net = net {
    val names = try (try api.get("/items").query(["page": "2"]).send()).json<List<Str>>();
    println(names.join(", "));
    println("{(try api.post("/items").json(["name": "gear"]).send()).status()}");
}
for r in net.requests() { println("{r.method} {r.url}"); }
// Output:
// nut, bolt
// 201 Created
// GET https://api.example.com/items?page=2
// POST https://api.example.com/items
```

## Errors

```tsootr fragment
// declared in std/net/http
@derive(Error, Problem, Debug)
variant BadRequest {
    @{ status: 400, msg: "missing path parameter {name}" }
    MissingParam(name: Str),

    @{ status: 400, msg: "parameter {name} is not a valid {expected}" }
    InvalidParam(name: Str, expected: Str),

    @{ status: 400, msg: "invalid body: {reason}" }
    InvalidBody(reason: Str),

    @{ status: 413, msg: "body larger than {limit} bytes" }
    TooLarge(limit: Int),

    @{ status: 415, msg: "expected content type {expected}" }
    UnsupportedMediaType(expected: Str),
}

@derive(Error, Debug)
variant WsError {
    @{ msg: "connection closed ({code}): {reason}" }
    Closed(code: CloseCode, reason: Str),

    @{ msg: "message larger than {limit} bytes" }
    MessageTooLarge(limit: Int),

    @{ msg: "WebSocket protocol error: {reason}" }
    Protocol(reason: Str),

    @{ msg: "no message received for {after}" }
    Timeout(after: Duration),

    @{ msg: "invalid message: {cause}", source: cause }
    Decode(cause: json.DecodeError),
}

@derive(Error, Debug)
variant Error {                                   // http.Error, for the client
    @{ msg: "request to {url} failed: {cause}", source: cause }
    Connect(url: Str, cause: NetError),

    @{ msg: "request to {url} failed: {cause}", source: cause }
    Tls(url: Str, cause: TlsError),

    @{ msg: "{url} answered {status}" }
    Status(url: Str, status: Status, body: Str),

    @{ msg: "request to {url} timed out" }
    Timeout(url: Str),

    @{ msg: "invalid response from {url}: {reason}" }
    Decode(url: Str, reason: Str),
}
```

## Testing

`TestClient` calls a `Router` directly, in memory: no port, no network.

```tsootr
test "unknown todos give 404" {
    using Todos = MemTodos.new() {
        val app = TestClient.new(routes());
        val res = app.get("/todos/42");
        expect_eq(res.status, Status.NotFound);
        expect_eq(res.json()["code"].as_str(), some("not_found"));
    }
}
```

| Signature | Description |
|---|---|
| `TestClient.new(r: Router) -> TestClient` | a client that calls `r` in memory |
| `fn get(self, path: Str) -> TestResponse` | also `head`, `delete` and `options` |
| `fn post(self, path: Str, json: T) -> TestResponse` | with a JSON body; also `put` and `patch` |
| `fn with_header(self, name: Str, value: Str) -> TestClient` | another client for the same router that adds this header to every request; the original client is unchanged |
| `TestResponse` | `status: Status`, `headers`, `fn text(self) -> Str`, `fn bytes(self) -> Bytes`, `fn json(self) -> Json` |
| `fn ws(self, path: Str) -> TestWebSocket fails WsError` | opens an in-memory WebSocket to the router: `send_text`, `send_json`, `fn recv(mut self) -> Option<Message> fails WsError`, `close` |
| `fn sse(self, path: Str) -> TestSse` | reads an SSE response: `fn next(mut self) -> Option<Event>`, `fn take(mut self, n: Int) -> List<Event>` (fewer when the stream ends first) |
| `fn post_sse(self, path: Str, json: T) -> TestSse` | the same for an SSE response to a `POST` with a JSON body |

```tsootr
test "messages are echoed to the room" {
    using ChatRooms = MemRooms.new() {
        val app = TestClient.new(chat_routes());
        mut alice = try app.ws("/rooms/1/ws");
        mut bob = try app.ws("/rooms/1/ws");
        try alice.send_json(ChatMessage { from: "alice", text: "hi" });
        val msg = expect_some(try bob.recv());
        expect_eq(try msg.json<ChatMessage>(), ChatMessage { from: "alice", text: "hi" });
    }
}
```

Under `@deterministic`, in-memory sockets and streams run on the deterministic scheduler, so ordering bugs can be replayed ([11](https://github.com/tsootr/book/blob/main/11-testing.md#testing-concurrent-code)).

For outgoing requests made by the code under test, use `FakeNet` ([net](net.md#testing)). `http.parse_request(data: Bytes) -> Request fails BadRequest` parses raw bytes, which is useful for fuzzing ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [14](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) for a complete service built step by step.
- [json](json.md) for `@derive(Data)`, and [08](https://github.com/tsootr/book/blob/main/08-errors.md#http-responses-deriveproblem) for `@derive(Problem)`.
- [html](html.md) for `html"…"` templates and forms.
- [tls](tls.md), [compress](compress.md), [metrics](metrics.md) and [redis](redis.md) for what the middleware builds on.
- [testing](testing.md#fakes) for `FakeNet`.

## Design rationale

- **A handler is a function.** No base class, no registration beyond the router: a handler takes a `Request` (or typed extractors) and returns a value or fails. Tests call it like any function, or call the whole router through `TestClient`.
- **Errors become responses by derive.** Writing a status code by hand in every handler drifts from the error it describes. `@derive(Problem)` keeps the status next to the error case, and `try` carries it to the router.
- **One task per request, cancelled with the client.** Work the handler starts lives in the request's scope, so a client that disconnects or a deadline that passes stops the work instead of leaving it running.
- **Safe defaults.** Body limits, timeouts, panic isolation, graceful shutdown and same-origin WebSockets are on without configuration; turning one off is a visible line of code.
- **Each client has its own connections.** A pool that all clients share would be hidden global state: under `using Net = fake`, a request could get a connection that was opened with the real network.
- **SSE before WebSockets.** Most "live" features only push from the server. SSE is a plain response that proxies understand and browsers reconnect by themselves, so the page recommends it unless the client must send a flow of messages.
