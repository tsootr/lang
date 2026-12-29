# HTML: `std/html`

Generating HTML pages and fragments. You write the markup directly in your code as an `html"…"` template literal. The compiler parses it as HTML, checks it, and escapes every inserted value according to where it appears, so a page can't be broken, and can't be attacked, by data that happens to contain `<`, `"` or `javascript:`.

```tsootr
import std/encoding.{url};
import std/html;
import std/html.{Html, Url, Attrs, json, json_attr};
```

For XML documents and XML APIs, see [xml](xml.md): the same template rules, with XML parsing and `@derive(Xml)`.

The examples use the `User` and `Order` types of [fixtures/html.tsr](fixtures/html.tsr).

```tsootr
fn user_list(users: List<User>, me: User) -> Html => html"""
    <ul class="users">
      <li :for={u in users} class={["me": u.id == me.id]}>
        <a href={url"/users/{u.id}"}>{u.name}</a>
        <span :if={u.admin} class="badge">admin</span>
      </li>
    </ul>
    <p :if={users.is_empty()}>No users yet.</p>
    """;

val page = user_list([ann(), bob(), User { id: 3, name: "<script>", admin: false }], me: bob());
println(page.select("li.me").map(fn(li) => li.text().trim()));
println(page.select("a")[2].html());                // the name is escaped
// Output:
// [Bob]
// <a href="/users/3">&lt;script&gt;</a>
```

Guide: [14 — HTML pages](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#html-pages). Complete example: [page.tsr](https://github.com/tsootr/examples/blob/main/templates/page.tsr).


There is no separate template language and no template files: a template is an ordinary expression, a page is an ordinary function, and a component is an ordinary function called with tag syntax. The editor, the type checker, rename and "go to definition" work inside templates like everywhere else.

## The rules in one table

| You write | Meaning |
|---|---|
| `{expr}` in text | inserts the value, HTML-escaped |
| `attr={expr}` | an attribute whose value is computed, attribute-escaped |
| `attr="text {expr}"` | a quoted attribute with interpolation, also escaped |
| `<li :for={x in xs}>` | repeats the element for each item |
| `<p :if={cond}>` … `<p :else>` | keeps the element only when the condition holds; `:else` on the next element is the alternative |
| `<template :for=…>` / `<template :if=…>` | groups several elements without adding a wrapper element to the output |
| `<.card title={t}>…</.card>` | calls the component function `card` |
| `<:footer>…</:footer>` | passes a named slot to the enclosing component |
| `{..attrs}` | spreads extra attributes from an `Attrs` value |
| `{{`, `}}` | literal braces |

## Parsing and checking

The contents of an `html"…"` literal are parsed **at compile time**. These are compile errors:

- a tag that is not closed, or closed in the wrong order (`<b><i></b></i>`);
- an unknown element name (`<dvi>`), except custom elements, which contain a `-` (`<user-card>`);
- a duplicate attribute;
- a closing tag for a void element (`</br>`); void elements (`<br>`, `<img>`, `<input>`, `<meta>`, …) take no closing tag;
- an interpolation in a place where escaping can't be safe (see below).

```
error[E1401]: unclosed element <section>
  --> src/pages/home.tsr:12:5
   |
12 |     <section class="hero">
   |     ^^^^^^^^^^^^^^^^^^^^^^ opened here
18 |     """;
   |     --- the literal ends before </section>
```

Whitespace is kept as written, except that the common indentation of a `"""` literal is removed. `tsootr fmt` doesn't change the HTML inside literals, because spaces are a part of it.

## Escaping by position

Each `{…}` is escaped for the place where it appears. The rule is decided at compile time from the structure of the template, not at run time.

| Position | What is accepted | Escaping |
|---|---|---|
| text between tags | any `ToHtml` value | `<`, `>`, `&`, `"`, `'` become entities |
| attribute value | any `ToHtml` value, `Bool` for boolean attributes, `Map<Str, Bool>` for `class` | attribute escaping |
| URL attribute (`href`, `src`, `action`, `formaction`, `poster`, …) | only `Url` values (from `url"…"`, `Url.parse` or `Url.trusted`) | percent-encoding by part; `javascript:` and `data:` URLs can't be produced |
| `style` attribute, `<style>` | no interpolation (compile error) | use classes, or `style={css_vars(["--accent": color])}` for custom properties |
| `<script>`, event attributes (`onclick`, …) | no interpolation (compile error `E1403`) | pass data with `data-x={json_attr(v)}` or `<script type="application/json">{json(v)}</script>` |
| element or attribute **name** | no interpolation | names are always literal |

**`ToHtml`** is the trait for values that can be inserted. `Str`, `Char`, the numeric types, `Bool`, `Url`, `Html`, `Option<T>` (nothing for `none`) and `List<T>` (items one after the other) implement it. Other types are inserted by converting them explicitly: `{price.to_str()}`, or by implementing `ToHtml`.

**The only way around escaping** is `Html.raw(s)`, which inserts `s` unchanged. Use it for HTML you produced yourself (Markdown rendered by a trusted converter, for example). The lint `raw-html` reports every use so it can be reviewed.

## Loops and conditions

```tsootr
fn orders_table(orders: List<Order>) -> Html => html"""
    <table>
      <tr :for={(i, order) in orders.enumerate()} class={["odd": i % 2 == 1]}>
        <td>{order.id}</td>
        <td>{order.total.to_str()}</td>
        <td :if={order.paid}>paid</td>
        <td :else>due {order.due.format("DD MMM")}</td>
      </tr>
    </table>
    <template :if={orders.is_empty()}>
      <h2>No orders</h2>
      <p>Orders you place will appear here.</p>
    </template>
    """;

val table = orders_table(sample_orders());
println(table.select("tr.odd td").map(fn(td) => td.text()));
println(orders_table([]).select("h2").len());
// Output:
// [1042, 99.00, due 15 Mar]
// 1
```

- `:for={pattern in expr}` accepts any iterable and any pattern, as in a `for` loop.
- `:if` and `:for` can be on the same element: the condition is checked for each item.
- For anything more complex, use an expression: `{match status { .Active => html"<b>active</b>", .Closed => html"closed" }}`, `{note ?? "—"}`, or a call to a function returning `Html`.

## Components

A component is a function returning `Html`, called with tag syntax: `<.name attr={value}>`. Attributes become arguments **by name**, the content between the tags becomes the `children` parameter, and named slots become parameters of type `Html` (or `Option<Html>` when optional).

```tsootr
fn card(title: Str, children: Html, footer: Option<Html> = none, tone: Tone = .Neutral) -> Html => html"""
    <article class={["card": true, "card-warning": tone == .Warning]}>
      <h2>{title}</h2>
      {children}
      <footer :if={footer.is_some()}>{footer}</footer>
    </article>
    """;

fn storage_warning(used_pct: Int) -> Html => html"""
    <.card title="Disk almost full" tone={.Warning}>
      <p>{used_pct}% of your storage is used.</p>
      <:footer><a href={url"/billing"}>Upgrade</a></:footer>
    </.card>
    """;

val warning = storage_warning(93);
println(warning.select("article")[0].attr("class"));
println(warning.select("footer a")[0].text());
// Output:
// some(card card-warning)
// Upgrade
```

- The call is type-checked like any call: a missing required attribute, an unknown attribute or a value of the wrong type is a compile error that points into the template.
- A literal attribute (`title="Disk almost full"`) is passed as a `Str`. Use `{…}` for other types: `tone={.Warning}`, `count={3}`.
- A component from another module is called with its module path: `<.ui.button>`.
- Component names follow the function naming rule (`snake_case`), and the leading `.` distinguishes them from HTML elements.
- A component that accepts arbitrary extra attributes declares `rest: Attrs`, and spreads them: `<button {..rest}>`.

## Layouts

A layout is a component that takes the page content as `children` and other parts as slots. There is no inheritance or "block override" mechanism to learn.

```tsootr
fn layout(title: Str, children: Html, head: Option<Html> = none) -> Html => html"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <title>{title} · Notes</title>
        <link rel="stylesheet" href={url"/static/app.css"}>
        {head}
      </head>
      <body>
        <main>{children}</main>
      </body>
    </html>
    """;
```

## Attributes

| Form | Output |
|---|---|
| `disabled={locked}` | `disabled` when `true`, nothing when `false` (for every boolean attribute: `checked`, `selected`, `hidden`, `required`, `readonly`, …) |
| `class={["btn": true, "active": on]}` | `class="btn active"`: the classes whose condition is true |
| `value={name}` with `name: Option<Str>` | the attribute is left out when `none` |
| `{..attrs}` | every attribute of an `Attrs` value; attributes written explicitly win |
| `aria-label={label}`, `data-id={id}` | `aria-*` and `data-*` attributes are accepted on every element |

`Attrs` is built with `Attrs.of(["id": "main", "data-role": "nav"])` and `fn with(own self, name: Str, value: Str) -> Attrs`.

## The `Html` type

| Signature | Description |
|---|---|
| `html"…"` | a literal; its type is `Html` |
| `Html.empty() -> Html` | no content: renders as nothing |
| `Html.text(s: Str) -> Html` | escaped text |
| `Html.raw(s: Str) -> Html` | unescaped (lint `raw-html`) |
| `Html.join(parts: List<Html>, sep: Html = Html.empty()) -> Html` | the parts one after the other, with `sep` between them |
| `fn to_str(self) -> Str` | renders the whole document |
| `fn write_to(self, mut w: Writer) -> () fails IoError` | renders while writing, without building the string |
| `fn len_hint(self) -> Int` | estimated size, used to pre-allocate |

`Html` is an immutable tree of fragments: copying it is cheap, and joining pieces doesn't copy text. It implements `Show` (the rendered HTML), `Debug`, `Eq` and `IntoResponse`, so a handler can return it directly. Building `Html` is **pure**: a function returning `Html` needs no capability, so templates can't do I/O, and they can be tested without fakes.

With [http](http.md):

| Signature | Description |
|---|---|
| `Response.html(body: Html, status: Status = Status.Ok) -> Response` | sets `text/html; charset=utf-8` |
| `Response.html_stream(body: Html) -> Response` | sends the page in chunks as it renders, so the browser can start loading the head early |
| `Response.fragment(body: Html) -> Response` | an HTML fragment for partial page updates (no `<!DOCTYPE>` check) |

## URLs: `Url`

| Signature | Description |
|---|---|
| `url"…"` | a URL template: each `{value}` is percent-encoded for its part (path segment, query value); the result is a `Url` |
| `Url.parse(s: Str) -> Url fails DecodeError` | a URL from outside; only `http`, `https`, `mailto` and relative URLs are accepted |
| `Url.trusted(s: Str) -> Url` | a constant URL you wrote yourself; the argument must be a string literal |
| `fn with_query(own self, name: Str, value: Str) -> Url` | adds a query parameter, encoded |

`Url` is the same type as in [encoding](encoding.md#url).

```tsootr
val search = "café & bar";
println(url"/search?q={search}".with_query("page", "2"));
println(Url.parse("javascript:alert(1)").is_err());
println(Html.text("<b>bold?</b>"));
// Output:
// /search?q=caf%C3%A9%20%26%20bar&page=2
// true
// &lt;b&gt;bold?&lt;/b&gt;
```

## Data for scripts

| Signature | Description |
|---|---|
| `json(value: T) -> Html` | `T: Data`; JSON safe to place inside `<script type="application/json">` (escapes `</script>` and `<!--`) |
| `json_attr(value: T) -> Str` | `T: Data`; JSON for a `data-*` attribute |
| `css_vars(vars: Map<Str, Str>) -> Str` | a `style` value that sets CSS custom properties only, with each value checked |

## Forms

`<form>` elements with `method="post"` get a hidden CSRF token field automatically when the request goes through `http.middleware.csrf()`; `{csrf_field()}` inserts it explicitly in other cases.

## Plain text

For text that needs no escaping (emails, command-line output, generated code), use an ordinary multi-line string with interpolation: `"""Hello {name}, …"""`. A plain `Str` can't be used where `Html` is expected, so plain text is never sent as HTML by mistake.

## Errors

| Code | Error |
|---|---|
| `E1401` | malformed markup: unclosed, misnested or unknown element, duplicate attribute |
| `E1402` | a value that is not `ToHtml` inserted in text |
| `E1403` | interpolation inside `<script>`, `<style>` or an event attribute |
| `E1404` | a URL attribute given a `Str` instead of a `Url` |
| `E1405` | a component call with a missing, unknown or mistyped attribute or slot |

```
error[E1404]: `href` needs a `Url`, found `Str`
  --> src/pages/profile.tsr:8:16
   |
 8 |     <a href={user.website}>website</a>
   |              ^^^^^^^^^^^^ this is a `Str`
   = help: validate it with `Url.parse(user.website)`, which rejects `javascript:` URLs
```

## Testing

Templates are pure functions, so tests call them directly:

| Signature | Description |
|---|---|
| `expect_snapshot(page(data))` | compares the rendered HTML, normalised (attribute order, whitespace), with the stored snapshot ([testing](testing.md#assertions)) |
| `fn select(self, css: Str) -> List<Element>` | on `Html`: the elements matching a CSS selector |
| `Element` | `fn text(self) -> Str`, `fn attr(self, name: Str) -> Option<Str>`, `fn has_class(self, c: Str) -> Bool`, `fn html(self) -> Html` |

```tsootr
test "the current user is highlighted" {
    val page = user_list([ann(), bob()], me: bob());
    expect_eq(page.select("li.me").map(fn(li) => li.text().trim()), ["Bob"]);
}
```

Other formats work the same way: `sql`, `url` and `shell` are template literals too, and libraries can add their own ([15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals)).

## See also

- [http](http.md#response) for `Response.html`, sessions and CSRF protection.
- [xml](xml.md), whose templates follow the same rules.
- [15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals) for how template literals work, and [time-locale](time-locale.md) for dates in the reader's language.

## Design rationale

- **Markup checked at compile time.** Parsing the template when the program is built turns unclosed elements and misspelt attributes into compile errors instead of broken pages.
- **Escaping by position.** The right escaping depends on where a value lands: text, an attribute, a URL. The compiler knows the position, so every value is escaped correctly, and positions where no escaping is safe (inside `<script>`) refuse interpolation.
- **Templates are pure functions.** A function returning `Html` can't do I/O, so a page is tested by calling it, and rendering can't be slowed down by a hidden query.
- **`Str` is not `Html`.** Text never becomes markup by accident; `Html.raw` is the one explicit way, and a lint marks it.
