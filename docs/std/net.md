# Networking: `std/net`

TCP and UDP sockets, DNS lookups and addresses. Most services never use this module directly: [http](http.md) and [sql](sql.md) are built on it. Every operation needs the `Net` capability, so tests use `FakeNet` and never open a real connection.

```tsootr
import std/net;
import std/net.{TcpListener, TcpStream, UdpSocket, SocketAddr, IpAddr, IpNet, NetError};
import std/io.{IoError, Read, Write};
```

```tsootr no_run
fn echo_server() -> () fails NetError with Net, Log {
    val listener = try TcpListener.bind("0.0.0.0:7000");
    scope {
        loop {
            val (conn, peer) = try listener.accept();
            spawn {
                log.info("connection from {peer}");
                echo(conn) catch e { log.warn("{peer}: {e}"); };
            }
        }
    }
}

/// Sends each line back.
fn echo(own conn: TcpStream) -> () fails IoError, Utf8Error {
    mut (input, output) = conn.split();
    while try input.read_line() is some(line) {
        try output.writeln(line);
        try output.flush();                          // the other side waits for it
    }
}
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities); most network code goes through [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

Reads and writes suspend the task, not the thread: thousands of connections each in their own task are normal ([runtime](https://github.com/tsootr/lang/blob/main/docs/reference/runtime.md)). Each connection is an open file. A program raises its limit for open files as far as the user allows, which `ulimit -Hn` shows.

## TCP

| Signature | Description |
|---|---|
| `TcpListener.bind(addr: Str) -> TcpListener fails NetError with Net` | listens on `addr`; see [addresses as text](#addresses-as-text) |
| `fn accept(self) -> (TcpStream, SocketAddr) fails NetError` | waits for the next connection. Several tasks may wait at the same time; each connection goes to one of them |
| `fn local_addr(self) -> SocketAddr` | the actual port when bound to `:0` |
| `TcpStream.connect(addr: Str) -> TcpStream fails NetError with Net` | resolves the host name first, and tries its addresses one after the other |
| `TcpStream.connect_timeout(addr: Str, d: Duration) -> TcpStream fails NetError, TimedOut with Net, Clock` | the same, giving up after `d` |
| `fn reader(mut self) -> Reader` / `fn writer(mut self) -> Writer<TcpWriter>` | buffered streams ([io](io.md)) |
| `fn split(own self) -> (Reader, Writer<TcpWriter>)` | the reading and writing halves, usable at the same time (or by two tasks) |
| `fn local_addr(self) -> SocketAddr`, `fn peer_addr(self) -> SocketAddr` | the addresses of this end and of the other end |
| `fn set_nodelay(mut self, on: Bool) -> ()` | sends small writes immediately. It is on from the start, because a `Writer` already collects small writes |
| `fn shutdown(mut self) -> ()` | closes the writing side: the other end reads up to here, and then the end of the stream |
| `fn upgrade_tls(own self, cfg: tls.ClientConfig, host: Str) -> TlsStream fails TlsError` | ([tls](tls.md)) |

`TcpStream` implements `Read` and `Write` ([io](io.md)). A `TcpWriter` is its writing half.

1. A read waits until at least one byte has arrived, and returns what is there. 0 bytes are the end: the other end closed its writing side.
2. A `Writer` sends when 64 KiB have collected, and at `flush`, `finish` and its end. Call `flush` before you wait for an answer.
3. A connection is closed when its `TcpStream`, or both halves of `split`, are dropped. Dropping the writing half of `split` alone closes the writing side. Dropping a `Writer` that `writer()` returned closes nothing.
4. A task that is cancelled while it waits in one of these functions stops there. To limit how long a read may take, put it into a `timeout` ([task](task.md#functions)).

## UDP

| Signature | Description |
|---|---|
| `UdpSocket.bind(addr: Str) -> UdpSocket fails NetError with Net` | a socket that sends and receives single datagrams on `addr` |
| `fn local_addr(self) -> SocketAddr` | the actual port when bound to `:0` |
| `fn send_to(self, data: Bytes, to: SocketAddr) -> () fails NetError` | sends one datagram; delivery isn't guaranteed |
| `fn recv_from(self) -> (Bytes, SocketAddr) fails NetError` | waits for the next datagram and its sender |

## Addresses and DNS

| Signature | Description |
|---|---|
| `SocketAddr.new(ip: IpAddr, port: Int) -> SocketAddr` | an address from its parts. A port outside `0..=65535` panics |
| `SocketAddr.parse(s: Str) -> SocketAddr fails AddrParseError` | `"10.0.0.1:443"`, `"[::1]:80"` |
| `fn ip(self) -> IpAddr`, `fn port(self) -> Int` | on `SocketAddr` |
| `IpAddr.parse(s: Str) -> IpAddr fails AddrParseError` | IPv4 or IPv6 |
| `IpAddr.v4(a: Byte, b: Byte, c: Byte, d: Byte) -> IpAddr` | the IPv4 address `a.b.c.d` |
| `IpAddr.v6(high: UInt, low: UInt) -> IpAddr` | the IPv6 address with these upper and lower 64 bits |
| `fn is_loopback(self) -> Bool`, `is_private`, `is_v4`, `is_v6` | on `IpAddr` |
| `IpNet.parse(s: Str) -> IpNet fails AddrParseError` | a range such as `"10.0.0.0/8"`; `ip in net` tests membership |
| `net.lookup(host: Str) -> List<IpAddr> fails NetError with Net` | DNS resolution. The list isn't empty |

All address types are `Plain`, `Eq`, `Hash`, `Ord`, `Show`, `Parse` and `Data` (as strings).

1. An IPv6 address is shown in lower case, without leading zeros, and with `::` for the longest run of at least two groups that are 0, the first one if two are equally long.
2. An IPv4 address that is written as IPv6, such as `::ffff:10.0.0.1`, is the IPv4 address. IPv4 addresses are ordered before IPv6 addresses.
3. A number of an IPv4 address has no leading zeros: `010.0.0.1` isn't an address, because some programs read `010` as 8.
4. In a range, the bits after the prefix are 0: `10.0.0.1/8` isn't a range.
5. The private addresses are `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16` and `fc00::/7`.

```tsootr
val addr = try SocketAddr.parse("[::1]:8080");
println("{addr.ip()} {addr.port()} {addr.ip().is_loopback()}");
val office = try IpNet.parse("10.20.0.0/16");
println(try IpAddr.parse("10.20.3.4") in office);
println((try IpAddr.parse("192.168.1.10")).is_private());
// Output:
// ::1 8080 true
// true
// true
```

### Addresses as text

`bind` and `connect` take a host and a port, separated by `:`.

1. The host is an IP address or a name. An IPv6 address is in brackets: `[::1]:80`.
2. The port is a number from 0 to 65535. A text without a port fails with `BadAddr`.
3. `bind` without a host, such as `":8080"`, listens on every interface, for IPv4 and IPv6. With the port 0, the system chooses a free one.
4. `connect` needs a host.

### How names are resolved

1. An address as text is the result itself. `localhost`, and every name that ends in `.localhost`, is `127.0.0.1` and `::1`.
2. Then `/etc/hosts` is searched.
3. Then the servers in `/etc/resolv.conf` are asked, for IPv4 and IPv6 addresses. The entries `nameserver`, `search`, `domain`, and `ndots`, `timeout` and `attempts` in `options` are followed. Without the file, the server is `127.0.0.1`.
4. The result has the IPv4 addresses first, so `connect` tries them first.
5. Names consist of ASCII letters, digits, `-`, `_` and `.`. A name with other letters is written in the form that starts with `xn--`.
6. Answers aren't kept: the next lookup asks again. Use a caching server on the machine if this matters.
7. Other sources that a system can be set up to use, such as LDAP, are not asked.

A failed lookup is `DnsFailed`.

## Errors

```tsootr fragment
// declared in std/net
@derive(Error, Eq, Debug)
enum NetError {
    @{ msg: "connection refused by {addr}" }
    Refused(addr: Str),

    @{ msg: "could not resolve {host}" }
    DnsFailed(host: Str),

    @{ msg: "address {addr} already in use" }
    AddrInUse(addr: Str),

    @{ msg: "connection reset" }
    Reset,

    @{ msg: "invalid address {addr:?}" }
    BadAddr(addr: Str),

    @{ msg: "no room for another connection: {detail}" }
    Exhausted(detail: Str),        // too many open files, or too little memory: it can pass

    @{ msg: "network error: {detail}" }
    Other(detail: Str),
}

@derive(Error, Eq, Debug)
@{ msg: "invalid address {input:?}" }
struct AddrParseError { input: Str }
```

Once a connection is open, reading and writing fail with `IoError` ([io](io.md#errors)).

## Other networks

`Net` has these methods. Another implementation gives them, and the functions above call the current one:

```tsootr fragment
// declared in std/net
capability trait Net {
    fn listen(self, addr: Str) -> TcpListener fails NetError;
    fn connect(self, addr: Str) -> TcpStream fails NetError;
    fn bind_udp(self, addr: Str) -> UdpSocket fails NetError;
    fn lookup(self, host: Str) -> List<IpAddr> fails NetError;
}
```

`TcpStream.over(h)` makes a stream from a `StreamHandle`, `TcpListener.over(h)` a listener from a `ListenerHandle`, and `UdpSocket.over(h)` a socket from a `UdpHandle`:

```tsootr fragment
// declared in std/net
trait StreamHandle: Send {
    /// Up to `max` of the next bytes; none at the end.
    fn read(self, max: Int) -> Bytes fails IoError;
    /// Writes all of `data`.
    fn write(self, data: Bytes) -> () fails IoError;
    /// Closes the writing side.
    fn shutdown(self) -> ();
    fn local_addr(self) -> SocketAddr;
    fn peer_addr(self) -> SocketAddr;
    fn set_nodelay(self, on: Bool) -> () {}
    /// Closes the reading side: a task that waits for data gets the end.
    fn stop_reading(self) -> () {}
}

trait ListenerHandle: Send {
    fn accept(self) -> TcpStream fails NetError;
    fn local_addr(self) -> SocketAddr;
}

trait UdpHandle: Send {
    fn send_to(self, data: Bytes, to: SocketAddr) -> () fails NetError;
    fn recv_from(self) -> (Bytes, SocketAddr) fails NetError;
    fn local_addr(self) -> SocketAddr;
}
```

## Testing

`FakeNet` implements `Net` with in-memory hosts:

| Signature | Description |
|---|---|
| `FakeNet.new() -> FakeNet` | no host reachable |
| `fn respond(own self, route: Str, responses: List<Response>) -> FakeNet` | scripted HTTP responses for `"METHOD url"`, returned in order (the last one repeats) |
| `fn serve(own self, addr: Str, handler: fn(own TcpStream) -> ()) -> FakeNet` | a server that answers one request for each connection |
| `fn fail(own self, host: Str, e: NetError) -> FakeNet` | makes connections to `host` fail |
| `fn requests(self) -> List<RecordedRequest>` | every HTTP request that a host of `respond` got, for assertions: `method: Method`, `url: Str` with the query, `headers: Headers`, `body: Bytes` |

1. A host exists when `serve`, `respond` or `bind` named it. It gets an address such as `10.0.0.1`. Another name fails with `DnsFailed`, and a port where nobody listens with `Refused`. `localhost` always exists.
2. The handler of `serve` runs when the client reads the answer, or at the end of the connection if it never does. It gets everything that the client has sent until then. A handler that waits for more, although the client hasn't closed its writing side, panics: neither of them could go on.
3. For a dialogue, `bind` a `TcpListener` under `FakeNet`, and let a task accept the connections, as a real server does. The address `":80"` receives the connections to port 80 of every host.
4. Datagrams between sockets of the same `FakeNet` arrive in order. One that is sent to a place without a socket is lost.
5. The route of `respond` is the method and the whole address, with the query. Connections to an `https://` route count as secure. A request to such a host that has no route panics, and the message names it.
6. A copy of a `FakeNet` is the same network.

```tsootr
import std/testing.{FakeNet};

fn ask(addr: Str, question: Str) -> Str fails NetError, IoError, Utf8Error with Net {
    mut (input, output) = (try TcpStream.connect(addr)).split();
    try output.write_str("{question}\n");
    _ = try output.finish();
    (try input.read_line()) ?? ""
}

test "the client reads one line back" {
    val fake = FakeNet.new().serve("time.test:13", fn(conn) => {
        mut (input, output) = conn.split();
        _ = input.read_line() catch { _ => return };
        output.write_str("12:00\n") catch { _ => return };
        _ = output.finish() catch { _ => return };
    });
    using Net = fake {
        expect_eq(try ask("time.test:13", "now?"), "12:00");
    }
}
```

A server that greets first and then answers each line needs a task:

```tsootr
import std/testing.{FakeNet};

fn greet(own conn: TcpStream) -> () fails IoError, Utf8Error {
    mut (input, output) = conn.split();
    try output.writeln("hello");
    try output.flush();
    while try input.read_line() is some(line) {
        try output.writeln("you said {line}");
        try output.flush();
    }
}

test "the server greets and answers" {
    using Net = FakeNet.new() {
        val listener = try TcpListener.bind("chat.test:7000");
        scope {
            spawn {
                val (conn, _) = try listener.accept();
                try greet(conn);
            };
            mut (input, output) = (try TcpStream.connect("chat.test:7000")).split();
            expect_eq(try input.read_line(), some("hello"));
            try output.writeln("hi");
            _ = try output.finish();
            expect_eq(try input.read_line(), some("you said hi"));
        }
    }
}
```

See [11](https://github.com/tsootr/book/blob/main/11-testing.md#fakes-through-capabilities) for a complete example with HTTP.

## See also

- [http](http.md) and [sql](sql.md), built on this module.
- [tls](tls.md) for encrypted connections.
- [io](io.md) for the `Reader` and `Writer` streams of a connection.

## Design rationale

- **The network is a capability.** A function that opens connections says `with Net`, so a reader sees it in the signature and a test replaces the network with `FakeNet`.
- **Plain sockets, no callbacks.** Each connection is ordinary sequential code in its own task; the runtime suspends the task while it waits ([runtime](https://github.com/tsootr/lang/blob/main/docs/reference/runtime.md)).
- **Addresses are values.** `SocketAddr`, `IpAddr` and `IpNet` are parsed once and then compared, hashed and stored like numbers, which makes allow-lists (`ip in net`) simple and exact.
