# XML: `std/xml`

Reading and producing XML: converting your types to and from XML with `@derive(Xml)` (for XML APIs such as payment providers, banks, SOAP services or SAML), writing XML documents with `xml"…"` template literals (feeds, sitemaps, exports), and exploring documents of unknown shape as a tree of elements.

```tsootr
import std/xml;
import std/xml.{Xml, XmlDoc, Element};
```

Parsing is **safe by default**: external entities and DTDs are never resolved, and depth and size are limited, so a hostile document can't read your files or exhaust memory.

```tsootr
// Decoding a response from an XML API
@derive(Xml, Debug)
@{ xml: (rename: "PaymentResponse") }
struct PaymentResponse {
    @xml(attribute) id: Str,
    status: PaymentStatus,
    @xml(rename: "Amount") amount: Decimal,
    @xml(rename: "Message") message: Option<Str>,
}

@derive(Xml, Debug)
variant PaymentStatus { Accepted, Declined, Pending }

val body = """
    <PaymentResponse id="p-81"><status>Accepted</status><Amount>12.50</Amount></PaymentResponse>
    """;
val res = try xml.decode<PaymentResponse>(body);
println("{res.id} {res.amount} {res.message}");
// Output: p-81 12.50 none
```

```tsootr
// Producing a document from a template
struct Post { title: Str, url: Str, published: Time }

fn feed(posts: List<Post>) -> XmlDoc => xml"""
    <?xml version="1.0" encoding="utf-8"?>
    <rss version="2.0">
      <channel>
        <title>Engineering blog</title>
        <item :for={p in posts}>
          <title>{p.title}</title>
          <link>{p.url}</link>
          <pubDate>{p.published.format("ddd, DD MMM YYYY HH:mm:ss Z")}</pubDate>
        </item>
      </channel>
    </rss>
    """;
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) and [15 — Template literals](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals).

**Which to use:** `@derive(Xml)` when the XML maps to your types (most API work), `xml"…"` when you write a document whose layout you want to see (feeds, sitemaps, reports), and `xml.parse` with `Element` when you only need a few values from a document of unknown or very irregular shape.

## `xml"…"` templates

Template literals work as for HTML ([html](html.md)): the compiler parses the markup at compile time, and every `{value}` is escaped for its position. XML rules apply:

- element and attribute names are any well-formed XML names, including namespace prefixes (`<atom:link>`, `xmlns:atom="…"`);
- every element must be closed: empty elements are written `<br/>`;
- an optional `<?xml version="1.0" encoding="utf-8"?>` prolog at the start;
- `:for={x in xs}`, `:if={cond}`, `:else` and `<template>` work exactly as in HTML templates;
- there are no components; for reuse, call a function returning `XmlDoc` inside `{ }`.

| Position | Accepts | Escaping |
|---|---|---|
| text | any `ToXml` value: `Str`, numbers, `Bool`, `Url`, `Time`, `Date`, `XmlDoc`, `Option<T>`, `List<T>` | `<`, `>`, `&` become entities |
| attribute value | the same | attribute escaping (`"`, `'` too) |
| CDATA | `{xml.cdata(s)}` | wrapped in `<![CDATA[…]]>`, with any `]]>` inside split safely |
| names | no interpolation | names are always literal |

`XmlDoc.raw(s)` inserts text unchanged; the lint `raw-xml` reports it.

### `XmlDoc`

| Signature | Description |
|---|---|
| `xml"…"` | a literal; its type is `XmlDoc` |
| `XmlDoc.empty() -> XmlDoc`, `XmlDoc.join(parts: List<XmlDoc>) -> XmlDoc` | no content; several documents one after the other |
| `fn to_str(self) -> Str` | the document as text |
| `fn write_to(self, mut w: Writer) -> () fails IoError` | streams the document without building the string |
| `fn pretty(self) -> Str` | indented, for logs and debugging |

`XmlDoc` implements `Show`, `Debug`, `Eq` and `IntoResponse` (as `application/xml; charset=utf-8`): `Response.xml(doc)` or return it from a handler.

## `@derive(Xml)`

| Signature | Description |
|---|---|
| `xml.encode<T: Xml>(value: T) -> Str` | with an `<?xml?>` prolog |
| `xml.encode<T: Xml>(value: T, pretty: Bool) -> Str` | the same as `encode`, indented with 2 spaces when `pretty: true` |
| `xml.decode<T: Xml>(text: Str) -> T fails DecodeError` | also accepts `Bytes` |
| `xml.decode_reader<T: Xml>(mut r: Reader) -> T fails DecodeError, IoError` | the same as `decode`, from a stream |
| `xml.stream<T: Xml>(mut r: Reader, element: Str) -> Iter<T> fails DecodeError, IoError` | decodes each `<element>` of a large document one at a time: `xml.stream<Product>(&file.reader(), element: "product")` |

### How types map to XML

| Tsootr | XML |
|---|---|
| struct | an element named after the type (or `rename`), with one child element per field |
| field | a child element named after the field; `attribute` makes it an XML attribute, `text` makes it the element's text |
| `Str`, numbers, `Bool`, `Decimal` | text |
| `Option<T>` | the element is left out for `none`; a missing element decodes as `none` |
| `List<T>` | the element repeated once per item; `wrapper: "items"` puts them inside an `<items>` container |
| variant without data | its case name as text |
| variant with data | an element named after the case |
| `Time`, `Date`, `Duration` | ISO 8601 text |
| `Bytes` | base64 text |

### Attributes

| Attribute | On | Effect |
|---|---|---|
| `rename: "x"` | type, field, case | the element or attribute name |
| `rename_all: "PascalCase"` | type | also `"camelCase"`, `"kebab-case"`, `"snake_case"` |
| `attribute` | field | an XML attribute instead of a child element |
| `text` | field | the element's text content (at most one field) |
| `namespace: "uri"`, `prefix: "p"` | type, field | the element's namespace; declared once at the top when encoding |
| `wrapper: "name"` | `List` field | a container element around the repeated items |
| `skip`, `default`, `flatten` | field | as for `Data` ([json](json.md#attributes)) |
| `deny_unknown` | type | unknown elements are a decode error (by default they are ignored) |

## `Element`: the document tree

| Signature | Description |
|---|---|
| `xml.parse(text: Str) -> Element fails DecodeError` | the root element |
| `fn name(self) -> Str`, `fn namespace(self) -> Option<Str>` | the element's local name; its namespace URI |
| `fn attr(self, name: Str) -> Option<Str>` | the value of one attribute |
| `fn attrs(self) -> Map<Str, Str>` | every attribute, in document order |
| `fn children(self) -> List<Element>` | child elements, in order |
| `fn child(self, name: Str) -> Option<Element>` | the first child with that name |
| `fn text(self) -> Str` | all text inside, concatenated |
| `fn find(self, path: Str) -> Option<Element>` / `fn find_all(self, path: Str) -> List<Element>` | a simple path: `"channel/item/title"`, `"*/price"`, `"item[@id='3']"` |
| `fn decode<T: Xml>(self) -> T fails DecodeError` | converts a subtree to a typed value |

```tsootr
val posts = [
    Post { title: "Faster builds", url: "https://example.com/1", published: try Time.parse("2026-03-01T09:00:00Z") },
    Post { title: "Q & A", url: "https://example.com/2", published: try Time.parse("2026-03-08T09:00:00Z") },
];
val doc = try xml.parse(feed(posts).to_str());
val titles = doc.find_all("channel/item/title").map(fn(e) => e.text());
println(titles);                                    // `&` was escaped, and read back
println(doc.attr("version"));
// Output:
// [Faster builds, Q & A]
// some(2.0)
```

## Limits and security

| `XmlOptions` field | Default | Purpose |
|---|---|---|
| `max_depth` | 256 | nesting limit |
| `max_size` | 10 MB | document size limit for `decode` and `parse` (`stream` has no total limit) |
| `max_attributes` | 256 | per element |

Pass them as `options:` to any decoding function. DTDs (`<!DOCTYPE …>`) are rejected with `DtdNotAllowed`, and entities other than the five predefined ones (`&lt;`, `&gt;`, `&amp;`, `&quot;`, `&apos;`) and numeric references are never expanded. There is no option to enable them.

## Errors

```tsootr fragment
// declared in std/xml
@derive(Error, Debug)
variant DecodeError {                                   // xml.DecodeError
    @{ msg: "invalid XML at line {line}, column {column}: {reason}" }
    Syntax(line: Int, column: Int, reason: Str),

    @{ msg: "expected {expected} at `{path}`, found {found:?}" }
    WrongType(path: Str, expected: Str, found: Str),

    @{ msg: "missing element `{name}` at `{path}`" }
    MissingElement(path: Str, name: Str),

    @{ msg: "unknown element `{name}` at `{path}`" }
    UnknownElement(path: Str, name: Str),

    @{ msg: "DTDs are not allowed" }
    DtdNotAllowed,

    @{ msg: "document exceeds the {limit} limit" }
    LimitExceeded(limit: Str),
}
```

`path` names the location with element names, such as `PaymentResponse/Amount`.

## Testing

- `expect_snapshot(feed(posts))` compares the rendered document, normalised (attribute order, whitespace), with a stored copy ([testing](testing.md#assertions)).
- `xml.parse(doc.to_str())` gives an `Element` to query with `find` in assertions.
- `expect_err(xml.decode<PaymentResponse>(bad), .MissingElement(..))` checks error handling.

## See also

- [html](html.md), whose template rules `xml"…"` shares.
- [json](json.md) and [encoding](encoding.md) for other formats.
- [http](http.md#response) for `Response.xml`.

## Design rationale

- **Safe parsing without options.** External entities and DTDs let a document read local files or expand to gigabytes. Most applications never need them, so the parser never resolves them, and there is no switch to turn that on by mistake.
- **Three ways in, for three jobs.** A derive for documents that match types, templates for documents whose layout you want to see, and a tree for documents of irregular shape. Each is the shortest correct code for its job.
- **Templates are checked at compile time.** An unclosed element or a misplaced value is a compile error, and every value is escaped for its position, so a feed can't be broken by a title containing `<`.
