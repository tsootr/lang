# Addresses: `std/net/ip`

Addresses of computers and ranges of them, as values that are compared, hashed and stored like numbers. This module opens no connection and needs no capability.

```tsootr
import std/net/ip.{AddrParseError, IpAddr, IpNet, SocketAddr};
```

## Types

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

## Errors

```tsootr fragment
// declared in std/net/ip
@derive(Error, Eq, Debug)
@{ msg: "invalid address {input:?}" }
struct AddrParseError { input: Str }
```

## See also

- [net](net.md#addresses-as-text) for the addresses that `connect` and `bind` take, and [dns](dns.md) for the addresses of a name.
- [url](url.md) for addresses of pages.

## Design rationale

- **Addresses are values.** `SocketAddr`, `IpAddr` and `IpNet` are parsed once and then compared, hashed and stored like numbers, which makes allow-lists (`ip in net`) simple and exact.
