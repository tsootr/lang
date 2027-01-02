# UDP: `std/net/udp`

Single messages without a connection, called datagrams. They can get lost, arrive twice or in another order, so use them only for protocols that expect this. Opening a socket needs the capability `Net` ([net](net.md)).

```tsootr
import std/net.{NetError};
import std/net/udp.{UdpSocket};
import std/testing.{FakeNet};

using Net = FakeNet.new() {
    val server = try UdpSocket.bind("127.0.0.1:0");
    val client = try UdpSocket.bind("127.0.0.1:0");
    try client.send_to(b"ping", server.local_addr());
    val (data, from) = try server.recv_from();
    println("{data.len()} bytes from the client: {from == client.local_addr()}");
}
// Output: 4 bytes from the client: true
```

## `UdpSocket`

| Signature | Description |
|---|---|
| `UdpSocket.bind(addr: Str) -> UdpSocket fails NetError with Net` | a socket that sends and receives single datagrams on `addr` |
| `fn local_addr(self) -> SocketAddr` | the actual port when bound to `:0` |
| `fn send_to(self, data: Bytes, to: SocketAddr) -> () fails NetError` | sends one datagram; delivery isn't guaranteed |
| `fn recv_from(self) -> (Bytes, SocketAddr) fails NetError` | waits for the next datagram and its sender |

`addr` is an [address as text](net.md#addresses-as-text). `UdpSocket.over(h)` makes a socket from a handle of [another network](net.md#other-networks).

**Anybody can send to a socket,** and the address of the sender can be forged. Check what arrives, and don't answer a small request with a large response before the sender has shown that the address is right.

## See also

- [net](net.md) for the capability, the errors and tests.
- [tcp](tcp.md) for connections, where nothing is lost.
