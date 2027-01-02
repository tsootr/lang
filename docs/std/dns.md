# Names in the network: `std/net/dns`

Finds the addresses of a name, and what else its owner publishes, such as the servers for its mail. Most programs don't need this module: `TcpStream.connect` and [http](http.md) look names up themselves. Each function needs the capability `Net` ([net](net.md)).

```tsootr
import std/net/dns;
import std/net/dns.{Mx, Record};
import std/testing.{FakeNet};

val fake = FakeNet.new()
    .dns("example.com", [
        Record.Mx(Mx { priority: 20, host: "backup.example.com" }),
        Record.Mx(Mx { priority: 10, host: "mail.example.com" }),
        Record.Txt("shop-verification=4f7c"),
    ]);
using Net = fake {
    for m in try dns.mx("example.com") { println("{m.priority} {m.host}"); }
    println("shop-verification=4f7c" in try dns.txt("example.com"));
    println((try dns.mx("example.org")).len());
}
// Output:
// 10 mail.example.com
// 20 backup.example.com
// true
// 0
```

## Functions

| Signature | Description |
|---|---|
| `dns.lookup(host: Str) -> List<IpAddr> fails NetError with Net` | the addresses of a host. The list isn't empty: a name without an address fails with `DnsFailed` |
| `dns.mx(name: Str) -> List<Mx> fails NetError with Net` | the servers that receive mail for a domain, the ones to try first at the front |
| `dns.txt(name: Str) -> List<Str> fails NetError with Net` | the texts of a domain, for example to check that somebody owns it |
| `dns.srv(name: Str) -> List<Srv> fails NetError with Net` | where a service runs, such as `"_xmpp-client._tcp.example.com"`, sorted by `priority` |
| `dns.cname(name: Str) -> Option<Str> fails NetError with Net` | the name for which this one is an alias |
| `dns.reverse(ip: IpAddr) -> List<Str> fails NetError with Net` | the names that the owner of an address gives it, for logs |

```tsootr fragment
// declared in std/net/dns
struct Mx { priority: Int, host: Str }
struct Srv { priority: Int, weight: Int, port: Int, host: Str }
```

1. **No entry isn't an error.** Except for `lookup`, the result is empty if the name doesn't exist or has no entry of this kind. `DnsFailed` means that no server gave an answer, so it can work later.
2. These functions ask for exactly this name. Only `lookup` also looks into `/etc/hosts` and adds the domains of `search`.
3. A name in a result has no dot at the end. A domain that receives no mail says so with one entry whose `host` is empty.

**Don't trust the answers too much.** They aren't signed, so somebody in the network between can change them. And everybody can publish any name for their own address, so `reverse` proves nothing. Who the other side is, only [TLS](tls.md) shows. An entry whose name contains anything but visible ASCII characters is left out, because such names often end up in a log.

## How `lookup` finds an address

1. An address as text is the result itself. `localhost`, and every name that ends in `.localhost`, is `127.0.0.1` and `::1`.
2. Then `/etc/hosts` is searched.
3. Then the servers in `/etc/resolv.conf` are asked, for IPv4 and IPv6 addresses. The entries `nameserver`, `search`, `domain`, and `ndots`, `timeout` and `attempts` in `options` are followed. Without the file, the server is `127.0.0.1`.
4. The result has the IPv4 addresses first, so `connect` tries them first.
5. Names consist of ASCII letters, digits, `-`, `_` and `.`. A name with other letters is written in the form that starts with `xn--`.
6. Answers aren't kept: the next lookup asks again. Use a caching server on the machine if this matters.
7. Other sources that a system can be set up to use, such as LDAP, are not asked.

A failed lookup is `DnsFailed`.

## Testing

`FakeNet.dns(name, records)` publishes entries, as in the example. A name without them has none. `lookup` knows the hosts of `FakeNet` ([net](net.md#testing)).

```tsootr fragment
// declared in std/net/dns
variant Record { Mx(Mx), Srv(Srv), Txt(Str), Cname(Str), Ptr(Str) }
```

## See also

- [ip](ip.md) for `IpAddr`, and [net](net.md#errors) for `NetError`.
