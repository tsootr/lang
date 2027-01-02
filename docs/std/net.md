# Networking: `std/net`

The network as a capability: `Net` opens every connection, so a function that uses the network says so in its signature, and a test replaces the network with `FakeNet`. What you do with it is in the modules below:

| Module | Page | Contents |
|---|---|---|
| `std/net/http` | [http](http.md) | web server and client |
| `std/net/url` | [url](url.md) | `Url`, <code>url"…"</code> |
| `std/net/ip` | [ip](ip.md) | `IpAddr`, `SocketAddr`, `IpNet` |
| `std/net/tcp` | [tcp](tcp.md) | `TcpListener`, `TcpStream` |
| `std/net/udp` | [udp](udp.md) | `UdpSocket` |
| `std/net/dns` | [dns](dns.md) | the addresses of a name, and other entries |
| `std/net/tls` | [tls](tls.md) | encrypted connections (*planned*) |

`std/net` itself has the capability `Net`, its error `NetError`, and what an implementation of `Net` needs.

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities); most network code goes through [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

## Addresses as text

`bind` and `connect` of [tcp](tcp.md) and [udp](udp.md) take a host and a port, separated by `:`.

1. The host is an IP address or a name. An IPv6 address is in brackets: `[::1]:80`.
2. The port is a number from 0 to 65535. A text without a port fails with `BadAddr`.
3. `bind` without a host, such as `":8080"`, listens on every interface, for IPv4 and IPv6. With the port 0, the system chooses a free one.
4. `connect` needs a host.

## Errors

```tsootr fragment
// declared in std/net
@derive(Error, Eq, Debug)
variant NetError {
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
```

Once a connection is open, reading and writing fail with `IoError` ([io](io.md#errors)).

## Other networks

`Net` has these methods. Another implementation gives them, and the modules below `std/net` call the current one:

```tsootr fragment
// declared in std/net
capability trait Net {
    fn listen(self, addr: Str) -> ListenerHandle fails NetError;
    fn connect(self, addr: Str) -> StreamHandle fails NetError;
    fn bind_udp(self, addr: Str) -> UdpHandle fails NetError;
    fn lookup(self, host: Str) -> List<IpAddr> fails NetError;
    /// The entries of one kind that DNS has for a name, as bytes (RFC 1035). Names in them are complete.
    fn records(self, name: Str, kind: UInt16) -> List<Bytes> fails NetError => [];
    fn trusted_roots(self) -> List<Bytes> fails NetError => [];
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
    fn accept(self) -> StreamHandle fails NetError;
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
| `fn dns(own self, name: Str, records: List<Record>) -> FakeNet` | entries for [dns](dns.md#testing) |
| `fn fail(own self, host: Str, e: NetError) -> FakeNet` | makes connections to `host` fail |
| `fn requests(self) -> List<RecordedRequest>` | every HTTP request that a host of `respond` got, for assertions: `method: Method`, `url: Str` with the query, `headers: Headers`, `body: Bytes` |

1. A host exists when `serve`, `respond` or `bind` named it. It gets an address such as `10.0.0.1`. Another name fails with `DnsFailed`, and a port where nobody listens with `Refused`. `localhost` always exists.
2. The handler of `serve` runs when the client reads the answer, or at the end of the connection if it never does. It gets everything that the client has sent until then. A handler that waits for more, although the client hasn't closed its writing side, panics: neither of them could go on.
3. For a dialogue, `bind` a `TcpListener` under `FakeNet`, and let a task accept the connections, as a real server does. The address `":80"` receives the connections to port 80 of every host.
4. Datagrams between sockets of the same `FakeNet` arrive in order. One that is sent to a place without a socket is lost.
5. The route of `respond` is the method and the whole address, with the query. Connections to an `https://` route count as secure. A request to such a host that has no route panics, and the message names it.
6. A copy of a `FakeNet` is the same network.

```tsootr
import std/io.{IoError, Read, Write};
import std/net.{NetError};
import std/net/tcp.{TcpListener, TcpStream};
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

## Design rationale

- **The network is a capability.** A function that opens connections says `with Net`, so a reader sees it in the signature and a test replaces the network with `FakeNet`.
- **One module for each task.** A program that only compares addresses imports `std/net/ip` and needs no network.
- **`Net` returns handles,** and `TcpStream` and the others are made from them. So `std/net` doesn't depend on the modules below it.
