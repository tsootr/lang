# TCP: `std/net/tcp`

Connections over TCP, for protocols of your own. Most programs use [http](http.md) or [sql](sql.md), which are built on this module. Opening a connection needs the capability `Net` ([net](net.md)).

```tsootr
import std/io.{IoError, Read, Write};
import std/net.{NetError};
import std/net/tcp.{TcpListener, TcpStream};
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

Reads and writes suspend the task, not the thread: thousands of connections each in their own task are normal ([runtime](../reference/README.md#runtime)). Each connection is an open file. A program raises its limit for open files as far as the user allows, which `ulimit -Hn` shows.

## Connections

| Signature | Description |
|---|---|
| `TcpListener.bind(addr: Str) -> TcpListener fails NetError with Net` | listens on `addr`; see [addresses as text](net.md#addresses-as-text) |
| `fn accept(self) -> (TcpStream, SocketAddr) fails NetError` | waits for the next connection. Several tasks may wait at the same time; each connection goes to one of them |
| `fn local_addr(self) -> SocketAddr` | the actual port when bound to `:0` |
| `TcpStream.connect(addr: Str) -> TcpStream fails NetError with Net` | resolves the host name first, and tries its addresses one after the other |
| `TcpStream.connect_timeout(addr: Str, d: Duration) -> TcpStream fails NetError, TimedOut with Net, Clock` | the same, giving up after `d` |
| `fn reader(mut self) -> Reader` / `fn writer(mut self) -> Writer<TcpWriter>` | buffered streams ([io](io.md)) |
| `fn split(own self) -> (Reader, Writer<TcpWriter>)` | the reading and writing halves, usable at the same time (or by two tasks) |
| `fn local_addr(self) -> SocketAddr`, `fn peer_addr(self) -> SocketAddr` | the addresses of this end and of the other end |
| `fn set_nodelay(mut self, on: Bool) -> ()` | sends small writes immediately. It is on from the start, because a `Writer` already collects small writes |
| `fn shutdown(mut self) -> ()` | closes the writing side: the other end reads up to here, and then the end of the stream |

`TcpStream` implements `Read` and `Write` ([io](io.md)). A `TcpWriter` is its writing half.

1. A read waits until at least one byte has arrived, and returns what is there. 0 bytes are the end: the other end closed its writing side.
2. A `Writer` sends when 64 KiB have collected, and at `flush`, `finish` and its end. Call `flush` before you wait for an answer.
3. A connection is closed when its `TcpStream`, or both halves of `split`, are dropped. Dropping the writing half of `split` alone closes the writing side. Dropping a `Writer` that `writer()` returned closes nothing.
4. A task that is cancelled while it waits in one of these functions stops there. To limit how long a read may take, put it into a `timeout` ([task](task.md#functions)).

`TcpListener` and `TcpStream` fail with `NetError` ([net](net.md#errors)). Once a connection is open, reading and writing fail with `IoError` ([io](io.md#errors)).

`TcpStream.over(h)` and `TcpListener.over(h)` make them from a handle of [another network](net.md#other-networks).

## Testing

See [net](net.md#testing): `FakeNet` has servers in memory.

## See also

- [net](net.md) for the capability, the errors and tests.
- [tls](tls.md) for encrypted connections.
- [io](io.md) for the `Reader` and `Writer` streams of a connection.

## Design rationale

- **Plain sockets, no callbacks.** Each connection is ordinary sequential code in its own task; the runtime suspends the task while it waits ([runtime](../reference/README.md#runtime)).
