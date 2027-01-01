# Email: `std/mail`

Building email messages and sending them through an SMTP server: account confirmations, password resets, receipts, alerts. It works with any SMTP server or relay, including the SMTP endpoints of transactional email services.

```tsootr
import std/mail;
import std/mail.{Smtp, Message, Address, Attachment};
```

Connecting needs `Net`. Like a database handle ([sql](sql.md#connecting)), an `Smtp` is created once in `main` and passed to the code that sends.

```tsootr
import std/html;
import std/html.{Html};

struct Order { number: Int, email: Str }

fn receipt_page(order: Order) -> Html => html"<h1>Order {order.number}</h1><p>Thank you!</p>";

fn send_receipt(smtp: Smtp, order: Order, pdf: Bytes) -> () fails MailError {
    val from = try Address.parse("Shop <orders@shop.example>");
    val msg = Message.new(from, [try Address.parse(order.email)], "Your order {order.number}")
        .text("Thank you for your order. The receipt is attached.")
        .html(receipt_page(order))                       // an Html value from std/html
        .attach(Attachment.new("receipt.pdf", "application/pdf", pdf));
    _ = try smtp.send(msg);
}

val smtp = Smtp.memory();                            // keeps messages instead of sending them
try send_receipt(smtp, Order { number: 1042, email: "ada@example.com" }, b"%PDF-1.7");
val sent = smtp.sent()[0];
println("{sent.subject} → {sent.to.map(fn(a) => a.email())}");
// Output: Your order 1042 → [ada@example.com]
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

## Connecting

| Signature | Description |
|---|---|
| `mail.connect(url: Str) -> Smtp fails MailError with Net` | opens a connection pool; nothing is sent yet |
| `mail.connect_with(url: Str, opts: SmtpOptions) -> Smtp fails MailError with Net` | the same, with the options below |
| `fn ping(self) -> () fails MailError` | connects and authenticates, for health checks |

| URL | Meaning |
|---|---|
| `smtp://user:pass@host:587` | plain connection upgraded to TLS before authenticating (STARTTLS); the connection **fails** if the server doesn't offer TLS |
| `smtps://user:pass@host:465` | TLS from the start ([tls](tls.md)) |
| `smtp+insecure://host:25` | no TLS; accepted only for `localhost` and private addresses, such as a relay on the same machine |

Put the URL, with its password, in configuration marked `secret` ([config](config.md)), not in code.

| `SmtpOptions` field | Default | Meaning |
|---|---|---|
| `max` | `4` | connections in the pool |
| `timeout` | `30s` | for each SMTP command |
| `hello_name` | the host name | the name the client gives the server when it connects |
| `dkim` | `none` | `some(DkimKey.from_pem(selector: "mail", domain: "shop.example", pem: key))`: signs every message, for servers that don't sign for you |

An `Smtp` is `Copy` and `Send`, and copies share the pool, like `Db`.

## `Message`

| Signature | Description |
|---|---|
| `Message.new(from: Address, to: List<Address>, subject: Str) -> Message` | a message without a body yet |
| `fn text(own self, body: Str) -> Message` | the plain-text body |
| `fn html(own self, body: Html) -> Message` | the HTML body; with `text`, mail programs show the one they support |
| `fn cc(own self, a: List<Address>) -> Message`, `bcc`, `reply_to` | `bcc` addresses receive the message but aren't written in it |
| `fn attach(own self, a: Attachment) -> Message` | adds a file shown as an attachment |
| `fn inline(own self, a: Attachment, content_id: Str) -> Message` | an image shown inside the HTML body: `<img src="cid:logo">` |
| `fn header(own self, name: Str, value: Str) -> Message` | an extra header, such as `List-Unsubscribe` |
| `fn to_bytes(self) -> Bytes` | the complete MIME message, as it is sent |

Its fields can be read: `from`, `to`, `cc`, `bcc`, `subject`, `text_body: Option<Str>`, `html_body: Option<Html>`, `attachments: List<Attachment>`.

```tsootr
val a = try Address.parse("Ada Lovelace <ada@example.com>");
println("{a.name()} {a.email()}");
val from = try Address.new("shop@example.com");
val bad = Message.new(from, [a], "Hello\nBcc: everyone@example.com").text("hi");
_ = Smtp.memory().send(bad) catch { e => { println(e); return; } };
// Output:
// some(Ada Lovelace) ada@example.com
// invalid header Subject: line breaks are not allowed
```

Header values are encoded as needed for non-ASCII text, and a line break in a subject or header value is rejected (`InvalidHeader`), so text from users can't add headers to a message. A message with neither `text` nor `html` fails with `EmptyBody` when sent.

| Signature | Description |
|---|---|
| `Address.parse(s: Str) -> Address fails MailError` | `"ada@example.com"` or `"Ada Lovelace <ada@example.com>"`; checks the syntax only |
| `Address.new(email: Str, name: Option<Str> = none) -> Address fails MailError` | from its parts; the name is quoted as needed |
| `fn email(self) -> Str`, `fn name(self) -> Option<Str>` | the address alone; the display name |
| `Attachment.new(filename: Str, content_type: Str, data: Bytes) -> Attachment` | a file to attach, such as `("receipt.pdf", "application/pdf", pdf)` |

## Sending

| Signature | Description |
|---|---|
| `fn send(self, msg: Message) -> MessageId fails MailError` | delivers to the server; the server then sends it on |
| `fn send_all(self, msgs: List<Message>) -> List<Result<MessageId, MailError>>` | many messages over the pooled connections; one failure doesn't stop the others |

A successful `send` means the server **accepted** the message, not that it reached the inbox. A server can still bounce it later. Temporary failures (`4xx` answers, a dropped connection) are retried three times with a growing delay before failing with `Temporary`; permanent refusals (`5xx`) fail at once with `Rejected`.

For mail that must not be lost when the server is down, send from a background worker that reads a queue ([redis](redis.md#streams)), and acknowledge the job only after `send` succeeds.

## Errors

```tsootr fragment
// declared in std/mail
@derive(Error, Debug)
variant MailError {
    @{ msg: "invalid address {input:?}" }
    InvalidAddress(input: Str),

    @{ msg: "invalid header {name}: line breaks are not allowed" }
    InvalidHeader(name: Str),

    @{ msg: "the message has no body" }
    EmptyBody,

    @{ msg: "could not connect to {host}: {cause}", source: cause }
    Connect(host: Str, cause: NetError),

    @{ msg: "the server does not offer TLS" }
    NoTls,

    @{ msg: "authentication failed" }
    Auth,

    @{ msg: "the server refused the message ({code}): {reply}" }
    Rejected(code: Int, reply: Str),

    @{ msg: "temporary failure after {attempts} attempts ({code}): {reply}" }
    Temporary(attempts: Int, code: Int, reply: Str),
}
```

## Testing

`Smtp.memory()` returns an `Smtp` that keeps every message in memory instead of sending it. It needs no `Net`, and `fn sent(self) -> List<Message>` returns what was sent, in order:

```tsootr
test "the receipt is attached" {
    val smtp = Smtp.memory();
    try send_receipt(smtp, Order { number: 1042, email: "ada@example.com" }, b"%PDF-1.7");
    val msg = smtp.sent()[0];
    expect_eq(msg.subject, "Your order 1042");
    expect_eq(msg.attachments.map(fn(a) => a.filename), ["receipt.pdf"]);
}
```

`Smtp.memory(fail_with: some(MailError.Temporary(attempts: 3, code: 451, reply: "try later")))` makes every send fail, to test how the code handles an outage. For a whole application, a capability trait of your own with a generated fake is often simpler ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#user-defined-capabilities-dependency-injection)).

## See also

- [html](html.md) for the HTML body, and [config](config.md) for the server URL as a secret.
- [redis](redis.md#streams) for a queue of mail to send.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md#user-defined-capabilities-dependency-injection) to wrap sending in a capability of your own.

## Design rationale

- **TLS or nothing.** An SMTP URL that asks for TLS fails when the server doesn't offer it, instead of silently sending passwords and mail in clear; plain connections are allowed only to local relays.
- **Header injection is impossible.** Rejecting line breaks in header values means text from a user can't add recipients or headers to a message.
- **Accepted is not delivered.** `send` returns when the server accepts the message; the page says so, and points to a queue for mail that must not be lost.
