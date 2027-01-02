# Encrypted connections: `std/net/tls`

TLS 1.3 and 1.2 for clients and servers, written in Tsootr: no system library is needed. HTTPS in [http](http.md) and encrypted database connections in [sql](sql.md) use it on their own. Use this module for other protocols, or to change how certificates are checked.

**No outside expert has reviewed this code yet.** The same holds for the [cryptography](crypto.md) below it.

```tsootr
import std/io.{Write};
import std/net/tcp.{TcpListener, TcpStream};
import std/net/tls.{ClientConfig, ServerConfig, TlsStream};

/// Asks a server over an encrypted connection.
fn ask(question: Str) -> Option<Str> fails Error with Net, Clock {
    val conn = try TcpStream.connect("time.example.com:4433");
    mut tls = try TlsStream.connect(conn, ClientConfig.new(), host: "time.example.com");
    try tls.write(question.to_bytes());
    try tls.reader().read_line()
}

/// Answers every client in a task of its own.
fn serve(cfg: ServerConfig) -> () fails Error with Net, Clock {
    val listener = try TcpListener.bind(":4433");
    scope {
        loop {
            val (conn, _) = try listener.accept();
            spawn {
                mut tls = TlsStream.accept(conn, cfg) catch { _ => return };
                tls.write(b"12:00\n") catch { _ => return };
                tls.close();
            };
        }
    }
}
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

## `TlsStream`

| Signature | Description |
|---|---|
| `TlsStream.connect(own conn: TcpStream, cfg: ClientConfig, host: Str) -> TlsStream fails TlsError with Net, Clock` | encrypts a connection as its client, and checks that the other side is `host`: a name or an address |
| `TlsStream.accept(own conn: TcpStream, cfg: ServerConfig) -> TlsStream fails TlsError with Clock` | the same as its server |
| `reader()`, `writer()`, `split()`, `local_addr()`, `peer_addr()` | as for a [`TcpStream`](tcp.md). It also implements `Read` and `Write` of [io](io.md) |
| `fn close(own self) -> ()` | says that nothing more comes, and closes the connection. The end of the value does the same |
| `fn version(self) -> TlsVersion` | `.Tls13` or `.Tls12` |
| `fn alpn(self) -> Option<Str>` | the protocol that both sides chose, such as `"h2"` |
| `fn peer_certificates(self) -> List<Certificate>` | what the other side showed, its own certificate first |
| `fn into_tcp(own self) -> TcpStream` | for code that takes a `TcpStream`. What goes through it is still encrypted |

- **Both sides have 10 seconds to agree.** After that, `connect` and `accept` fail, so a client that says nothing can't keep a task forever.
- **Call `accept` in the task of the connection**, as above, and not in the loop. Otherwise one slow client holds up all others.
- **Reading and writing at the same time** works with the two halves of `split()`, as with a `TcpStream`.
- **A write that is cancelled ends the writing.** If a `timeout` stops it halfway, part of the data may be on its way already, so later writes fail with `IoError.BrokenPipe`.
- **An end that nobody announced is an error.** If the connection ends without the other side's notice, reading fails with `IoError.UnexpectedEof`. Otherwise, somebody in the network could cut a message short and it would look complete.

## `ClientConfig`

| Signature | Description |
|---|---|
| `ClientConfig.new() -> ClientConfig` | trusts the authorities that the computer trusts |
| `fn add_root(own self, cert: Certificate) -> ClientConfig` | also trusts this one: a private authority, or a single server that signed its certificate itself |
| `fn only_roots(own self, certs: List<Certificate>) -> ClientConfig` | trusts only these, and not those of the computer |
| `fn check(self, certs: List<Certificate>, host: Str) -> () fails TlsError with Net, Clock` | checks the certificates of a server, its own first, as `connect` does ([below](#what-is-checked)) |
| `fn client_cert(own self, certs: List<Certificate>, key: PrivateKey) -> ClientConfig fails TlsError` | what the client shows if the server asks for a certificate, its own first. Fails if the key belongs to another certificate |
| `fn min_version(own self, v: TlsVersion) -> ClientConfig` | `.Tls13` refuses TLS 1.2 |
| `fn alpn(own self, protocols: List<Str>) -> ClientConfig` | the protocols that the program speaks, the best one first. Panics if a name is empty or longer than 255 bytes |

**The authorities of the computer** come from the capability `Net`. `SystemNet` reads the file that `SSL_CERT_FILE` names, or else the usual one of the system, such as `/etc/ssl/certs/ca-certificates.crt`, once for each `ClientConfig` and its copies. So make one, and pass it on. A container image without such a file trusts nobody, and the error says so: install the package `ca-certificates`, or copy the file.

**There is no switch that turns the checks off.** For a server of your own during development, `add_root` with its certificate does what is needed.

## `ServerConfig`

| Signature | Description |
|---|---|
| `ServerConfig.new(certs: List<Certificate>, key: PrivateKey) -> ServerConfig fails TlsError` | shows these certificates, the server's own first. Fails if the key belongs to another certificate |
| `ServerConfig.from_pem_files(certs: Path, key: Path) -> ServerConfig fails TlsError with Fs` | the same from files, such as `fullchain.pem` and `privkey.pem` of Let's Encrypt |
| `fn certificates(self) -> List<Certificate>` | what it shows now |
| `fn reload(self) -> () fails TlsError with Fs` | reads the files again. Panics if the certificates aren't from files. Connections from then on get the new certificate. If it fails, the old one stays |
| `fn client_auth(own self, roots: List<Certificate>) -> ServerConfig` | accepts only clients with a certificate from one of these authorities. `peer_certificates` says who it is |
| `fn min_version(own self, v: TlsVersion) -> ServerConfig` | `.Tls13` refuses TLS 1.2 |
| `fn alpn(own self, protocols: List<Str>) -> ServerConfig` | the same for a server. If a client has names too, but none in common, they don't agree |

A copy of a `ServerConfig` is the same one, so `reload` reaches a server that runs already. Certificates are renewed every few weeks; call it when the system sends `SIGHUP`, or from time to time:

```tsootr fragment
spawn {
    loop {
        os.next_signal([.Hangup]);
        cfg.reload() catch { e => eprintln("the old certificate stays: {e}") };
    }
};
```

**The key must be P-256 or Ed25519.** RSA keys aren't supported for servers, and browsers don't accept Ed25519. Certbot makes P-256 keys unless it is told otherwise (`--key-type ecdsa`).

## Certificates and keys

| Signature | Description |
|---|---|
| `Certificate.from_pem(text: Str) -> List<Certificate> fails TlsError` | every certificate in the text, in order |
| `Certificate.from_der(data: Bytes) -> Certificate fails TlsError` | one certificate in its binary form |
| `fn dns_names(self) -> List<Str>`, `fn ip_addrs(self) -> List<IpAddr>` | for whom it is |
| `fn not_before(self) -> Time`, `fn not_after(self) -> Time` | when it is valid |
| `fn subject(self) -> Str`, `fn issuer(self) -> Str` | the names in it, for people |
| `fn sha256(self) -> Bytes` | its fingerprint |
| `fn to_der(self) -> Bytes` | its binary form |
| `PrivateKey.from_pem(text: Str) -> PrivateKey fails TlsError` | a key, which is shown as `***` |

## What is checked

A client accepts a server only if all of this holds:

1. A chain of signatures leads from the certificate to an authority that the client trusts, with at most 8 certificates between them. The order in which the server sends them doesn't matter.
2. Every certificate in the chain is valid now, by the capability `Clock`.
3. Each one above the first may sign others, may be used for servers, and has no limit that the chain breaks: on its length, or on the names below it.
4. The certificate is for `host`. Only its list of names counts. `*.example.com` stands for exactly one part, so for `a.example.com`, and neither for `example.com` nor for `a.b.example.com`.
5. It contains nothing marked as critical that this module doesn't know.

Signatures with SHA-1 and MD5, and RSA keys below 2048 bits, are refused. So are authorities with a P-521 key, which hardly anybody uses.

**What isn't checked: whether a certificate was revoked.** After a key is stolen, its certificate is accepted until it expires. The large browsers use lists of their own for this, and the authorities shorten the life of certificates instead.

## What the two sides agree on

| | TLS 1.3 | TLS 1.2 |
|---|---|---|
| Key exchange | X25519, P-256 | the same |
| Encryption | AES-128-GCM, AES-256-GCM, ChaCha20-Poly1305 | the same |
| Signature of the server, seen by a client | Ed25519, P-256, P-384, RSA with PSS | also RSA with PKCS #1 v1.5 |
| Signature of a server or client of this module | P-256, Ed25519 | the same |

There is no setting for these. Older kinds without forward secrecy, or with known weaknesses, don't exist here: no key exchange with RSA, no CBC, no compression, no renegotiation.

- **Both sides choose the newest version that both know.** If somebody in the network hides TLS 1.3 from them, they notice it and refuse.
- **A server whose certificate has a P-384 key needs TLS 1.3.** Over TLS 1.2, such a server shows its certificate only to clients that can also exchange keys with P-384.
- **With TLS 1.3, a client learns only when it reads that the server refused its certificate.** The standard lets the client send first.
- **Each connection begins anew.** Resuming an earlier one is *planned*. Sending data before the two sides agreed (0-RTT) isn't offered, because others could send it a second time.
- **Not safe against future quantum computers.** Somebody who records a connection today could read it if such a computer ever exists. The hybrid key exchange that prevents it (X25519MLKEM768) is *planned*.
- **The random numbers for keys come from the system**, and not from the capability `Rand`. A generator with a fixed seed, left over from a test, would otherwise make every connection readable.

## Errors

```tsootr fragment
// declared in std/net/tls
@derive(Error, Debug, Copy)
variant TlsError {
    @{ msg: "the certificate of {host} isn't trusted: {reason}" }
    Untrusted(host: Str, reason: Str),
    @{ msg: "the certificate isn't for {host}, but for {names}" }
    WrongHost(host: Str, names: Str),
    @{ msg: "the certificate of {host} expired on {at}" }
    Expired(host: Str, at: Time),
    @{ msg: "the certificate of {host} isn't valid before {at}" }
    NotYetValid(host: Str, at: Time),
    @{ msg: "no agreement on an encrypted connection: {reason}" }
    Handshake(reason: Str),
    @{ msg: "can't use this certificate: {reason}" }
    BadCertificate(reason: Str),
    @{ msg: "can't use this key: {reason}" }
    BadKey(reason: Str),
    @{ msg: "{cause}", source: cause }
    Io(cause: IoError),
}
```

After both sides agreed, `read` and `write` fail with an `IoError`. Data that was changed on its way ends the connection.

## Testing

`TestAuthority` of [testing](testing.md) is an authority for one test. A client trusts it with `add_root`:

```tsootr
import std/net/tls.{ClientConfig, TlsError};
import std/testing.{FakeClock, FakeNet, TestAuthority};

test "a certificate ends after a day" {
    val clock = FakeClock.at("2027-03-01T12:00:00Z");
    using Clock = clock, Net = FakeNet.new() {
        val ca = TestAuthority.new();
        val server = ca.server(["time.test"]);                  // a ServerConfig
        val client = ClientConfig.new().add_root(ca.root());
        expect_ok(client.check(server.certificates(), "time.test"));
        clock.advance(25h);
        expect_match(client.check(server.certificates(), "time.test"), .err(.Expired(_, _)));
    }
}
```

| Signature | Description |
|---|---|
| `TestAuthority.new() -> TestAuthority` | a new authority with a key of its own |
| `fn root(self) -> Certificate` | what a client has to trust |
| `fn server(self, names: List<Str>, valid_for: Duration = 24h) -> ServerConfig with Clock` | a server with a certificate for these names and addresses, valid from an hour ago |
| `fn client(self, name: Str) -> (List<Certificate>, PrivateKey) with Clock` | a certificate for a client |

Tests of an HTTPS client need none of this: `FakeNet.respond` answers at the level of HTTP ([net](net.md#testing)).

## Speed

Measured with TLS 1.3 in release builds on one computer. Agreeing takes a server with a P-256 key 5 to 6 ms of processor time, and a client 7 to 12 ms, depending on the certificates. So one processor core can begin about 170 connections a second. A server that sends back 200 MB needs 1.7 to 2 s of processor time for it with AES-128-GCM. Requests over a connection that is open already cost far less, so keep connections open, as the [HTTP client](http.md#http-client) does.

## See also

- [tcp](tcp.md) for the connections below it.
- [http](http.md) and [sql](sql.md), which use TLS on their own.
- [crypto](crypto.md) for keys and signatures, and [crypto/raw](crypto-raw.md) for what this module computes with.

## Design rationale

- **Written in Tsootr.** With a library of the system, a program would depend on the version that each machine has. One implementation behaves the same everywhere, with the same safety of memory as the rest of the program.
- **No way to turn the checks off.** Such a switch, meant for development, ends up in production. Trusting one more certificate solves the same problem and stays safe.
- **No list of cipher suites.** Every combination here is safe, and programs with a list of their own become outdated without anybody noticing.
- **`accept` is a function of the stream, and there is no listener for TLS.** With a listener, its loop would wait for each client until both sides agreed.
- **`reload` instead of watching files.** The program decides when, and sees the error.
