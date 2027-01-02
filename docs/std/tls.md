# Encrypted connections: `std/net/tls`

TLS 1.2 and 1.3 for clients and servers, implemented in Tsootr: no system library is needed. HTTPS in [http](http.md) and encrypted database connections in [sql](sql.md) use it automatically; use this module directly for custom protocols or certificate settings.

```tsootr
import std/net/tls.{ClientConfig, ServerConfig, Certificate, PrivateKey, TlsStream};
```

```tsootr no_run
import std/net/http;

// An HTTPS server with a certificate from files
val cfg = try ServerConfig.from_pem_files(cert: "tls/cert.pem", key: "tls/key.pem");
val server = try http.Server.bind(":443", tls: cfg);
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

## `ClientConfig`

| Signature | Description |
|---|---|
| `ClientConfig.default() -> ClientConfig` | trusts the operating system's root certificates, TLS 1.2+ |
| `fn add_root(own self, cert: Certificate) -> ClientConfig` | trust a private certificate authority |
| `fn client_cert(own self, cert: List<Certificate>, key: PrivateKey) -> ClientConfig` | mutual TLS |
| `fn min_version(own self, v: TlsVersion) -> ClientConfig` | `.Tls13` to refuse older versions |
| `fn alpn(own self, protocols: List<Str>) -> ClientConfig` | `["h2", "http/1.1"]` |
| `fn danger_accept_invalid_certs(own self) -> ClientConfig` | for local development only; the lint `insecure-tls` flags it outside tests |

## `ServerConfig`

| Signature | Description |
|---|---|
| `ServerConfig.new(cert: List<Certificate>, key: PrivateKey) -> ServerConfig` | serves the certificate chain `cert` (the server's certificate first) with its key |
| `ServerConfig.from_pem_files(cert: Path, key: Path) -> ServerConfig fails TlsError, FsError with Fs` | the same, from PEM files |
| `fn client_auth(own self, roots: List<Certificate>) -> ServerConfig` | require client certificates |
| `fn reload_from(own self, cert: Path, key: Path) -> ServerConfig` | re-reads the files when they change, for certificates renewed automatically |

## Certificates and keys

| Signature | Description |
|---|---|
| `Certificate.from_pem(text: Str) -> List<Certificate> fails TlsError` | every certificate in the PEM text, in order |
| `PrivateKey.from_pem(text: Str) -> PrivateKey fails TlsError` | the key is redacted in `Show` and `Debug` |
| `fn subject(self) -> Str`, `fn not_after(self) -> Time`, `fn dns_names(self) -> List<Str>` | on `Certificate` |

## `TlsStream`

`TlsStream.connect(own conn: TcpStream, cfg: ClientConfig, host: Str) -> TlsStream fails TlsError` encrypts an open connection ([tcp](tcp.md)). A server gets one from `TlsListener.accept`. It has the same `reader()` / `writer()` as a `TcpStream`, plus `fn peer_certificates(self) -> List<Certificate>` and `fn alpn(self) -> Option<Str>`.

## Errors

```tsootr fragment
// declared in std/net/tls
@derive(Error, Debug)
variant TlsError {
    @{ msg: "certificate for {host} is not trusted: {reason}" }
    Untrusted(host: Str, reason: Str),

    @{ msg: "certificate expired on {at}" }
    Expired(at: Time),

    @{ msg: "handshake failed: {reason}" }
    Handshake(reason: Str),

    @{ msg: "invalid PEM data: {reason}" }
    BadPem(reason: Str),
}
```

## Testing

Tests of HTTPS clients use `FakeNet` ([net](net.md#testing)), which answers at the HTTP level, so no certificate is needed. To test a server's TLS settings, create a private authority with `crypto` and trust it with `ClientConfig.default().add_root(ca)`.

## See also

- [tcp](tcp.md) for the connections below it.
- [http](http.md) and [sql](sql.md), which use TLS automatically.
- [crypto](crypto.md) for keys and signatures.

## Design rationale

- **Implemented in Tsootr.** A TLS stack from the system ties binaries to the versions installed on each machine. One implementation in the standard library behaves the same everywhere and is covered by the same memory-safety guarantees as the rest of the program.
- **Safe defaults.** TLS 1.2 or later, the system's trusted roots and certificate checks are on unless code turns them off, and the one setting that disables checks has a name that says so and a lint.
- **Keys don't leak into logs.** `PrivateKey` is redacted in `Show` and `Debug`, so logging a configuration never prints a key.
