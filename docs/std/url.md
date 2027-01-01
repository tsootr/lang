# Addresses: `std/net/url`

Building, reading and changing URLs, such as `https://example.com/docs?page=2`. Values are put into an address with `url"…"`, which writes each one so that it can't change the rest of the address. No capability is needed.

```tsootr
import std/net/url;
import std/net/url.{Url, UrlError};
```

```tsootr
val name = "a/b c";
val search = "café & bar";
val page = url"https://api.example.com/users/{name}?q={search}";
println(page);
println("{page.host()} {page.path()} {page.port():?}");
println(page.pairs()["q"]);
println(try page.join("../help#top"));
// Output:
// https://api.example.com/users/a%2Fb%20c?q=caf%C3%A9%20%26%20bar
// api.example.com /users/a%2Fb%20c some(443)
// some([café & bar])
// https://api.example.com/help#top
```

Guide: [14 — HTML pages](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#html-pages).

## The `url"…"` literal

The fixed text is checked during compilation, and each value is encoded for the place where it stands:

| Place | What can stand there |
|---|---|
| at the very beginning: `{base}/users/{id}` | a `Url`, to which the rest is added. Its query and its fragment are left out |
| in the path: `/users/{id}` | `Str`, a whole number or `Bool`. A `/` in it becomes `%2F`, so a value never adds a step |
| in the query: `?q={text}&page={n}` | the same types, as a name or as a value |
| after the `#` | the same types |
| before the path: in the scheme, the user, the host or the port | nothing: it is a compile error. Use a `Url` at the beginning, or `Url.parse` |

```tsootr
val base = try Url.parse("https://example.com/v1/");
println(url"{base}/orders/{7}?full={true}");
// Output: https://example.com/v1/orders/7?full=true
```

**A step of the path that would become `.` or `..` panics.** Programs that read an address take these steps as "stay here" and "go up", also in the form `%2E%2E`. With the name `..`, `/users/{name}/files` would lead to `/files`. Check names from outside before you use them in a path, as for every other input. An empty value panics where the address would then begin with `//`, because the next step would be taken for a host.

## `Url`

| Signature | Description |
|---|---|
| `Url.parse(s: Str, schemes: List<Str> = ["http", "https", "mailto"]) -> Url fails UrlError` | reads an address. Only these schemes are accepted, and addresses without a scheme, such as `/docs`, but not `//host/docs` |
| `fn scheme(self) -> Str` | `https`, in lower case; empty for an address without one |
| `fn host(self) -> Str` | in lower case, and an IPv6 address without its brackets; empty if there is none |
| `fn port(self) -> Option<Int>` | the port in the address, or else the usual one of `http`, `https`, `ws` and `wss` |
| `fn user(self) -> Str`, `fn password(self) -> Option<Secret>` | what stands before the `@`, decoded ([secret](secret.md)) |
| `fn path(self) -> Str` | as written in the address, so with `%2F` |
| `fn segments(self) -> List<Str>` | the steps of the path, decoded: `/a/b%20c` has `a` and `b c` |
| `fn query(self) -> Option<Str>` | the text after the `?`, as written |
| `fn pairs(self) -> Map<Str, List<Str>>` | the query, decoded: all values of each name |
| `fn fragment(self) -> Option<Str>` | the text after the `#`, decoded |
| `fn is_absolute(self) -> Bool` | whether it has a scheme |
| `fn same_origin(self, other: Url) -> Bool` | whether scheme, host and port are equal, which is where browsers draw the line between sites |
| `fn join(self, link: Str) -> Url fails UrlError` | where a link on this page leads. The link may have the schemes `http`, `https` and `mailto`, and that of this address |
| `fn with_query(own self, name: Str, value: Str) -> Url` | with one more pair in the query |
| `fn with_fragment(own self, text: Str) -> Url` | with another text after the `#` |

`Url` implements `Show`, `Debug`, `Eq`, `Ord`, `Hash`, `Copy`, `Parse` and `Data`, which reads and writes it as a string. With `Parse` and `Data`, the three schemes above are accepted.

```tsootr
val db = try Url.parse("postgres://app:s3cret@db.internal:5432/shop", schemes: ["postgres"]);
println("{db} {db.user()} {db.password()} {db.segments()}");
val link = Url.parse("javascript:alert(1)") catch { e => { println(e); url"/" } };
println(link);
// Output:
// postgres://app:***@db.internal:5432/shop app some(***) [shop]
// invalid address at byte 0: this scheme isn't accepted here
// /
```

### What is accepted

- **Only the schemes you name.** An address from outside can't be a `javascript:` or `file:` address by surprise. `javascript`, `vbscript` and `data` are refused even if you name them.
- **A password is never shown:** `Show`, `Debug` and `Data` write `***` in its place. `http` and `https` addresses with a user or a password are refused, as browsers do with links inside a page: `https://example.com@evil.example` is made to deceive.
- **One way to write each address.** The scheme and the host become lower case, the usual port is left out, and `.` and `..` in the path are resolved. Characters that can't stand in an address are encoded. So equal addresses are `==`.
- **A host is a name, an IPv4 address or an IPv6 address in brackets.** Numbers such as `0x7f.1`, which some programs take for `127.0.0.1`, are refused. So are letters outside ASCII: write such a name in its `xn--` form.
- **Spaces, control characters and `\` at places where programs disagree about them** are errors: at both ends, in the host, and a `\` anywhere before the query.

## Parts of an address

| Signature | Description |
|---|---|
| `url.encode(s: Str) -> Str` | for a step of a path, or a name or a value in a query: everything except letters, digits, `-`, `.`, `_` and `~` becomes `%XX` |
| `url.decode(s: Str) -> Str fails UrlError` | turns `%XX` back. A `+` stays a `+` |
| `url.encode_query(pairs: Map<Str, Str>) -> Str` | `a=1&b=2`, in the order of the map, also for the body of a form. A space becomes `%20` |
| `url.parse_query(s: Str) -> Map<Str, List<Str>> fails UrlError` | every value of every name, decoded. Here a `+` is a space, as browsers send it in forms |

```tsootr
println(url.encode_query(["q": "café & bar", "page": "2"]));
println(try url.parse_query("tag=a&tag=b+c&empty"));
// Output:
// q=caf%C3%A9%20%26%20bar&page=2
// [tag: [a, b c], empty: []]
```

## Errors

```tsootr fragment
// declared in std/net/url
@derive(Error, Eq, Debug)
@{ msg: "invalid address at byte {at}: {reason}" }
struct UrlError { at: Int, reason: Str }
```

The message doesn't contain the address, which may have a password in it.

## Testing

Every function here is pure, so tests call them directly. A property test checks that `url.decode(url.encode(s)) == s` for any text.

## See also

- [http](http.md#http-client) for requests, and [html](html.md#urls-url) for links in pages.
- [net](net.md#addresses-and-dns) for IP addresses and the lookup of names.
- [encoding](encoding.md) for base64 in an address: `base64.url_encode`.

## Design rationale

- **`url"…"` instead of joining texts.** Encoding each part by hand is easy to forget for one value. The literal does it for every value, for the place where it stands.
- **Schemes are named, not excluded.** A list of forbidden schemes is never complete. A program knows which ones it can work with.
- **Strict where programs disagree.** Many attacks use an address that the check and the request read differently. Refusing what is ambiguous leaves only one reading.
- **No `+` for a space when writing.** `%20` is right everywhere in an address. A `+` means a space only in a query.
