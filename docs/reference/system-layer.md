# The system layer

Code that uses addresses and the operating system directly. This page explains the rules and shows one example for each idea. The exact rules are in [the system layer](../rules/19-system-layer.md) (`R19xx`), and the functions in the source of `std/sys`. Most programs never need it.

The standard library and the runtime are written in Tsootr, without C or assembly. A small part of them talks to the kernel, and it needs what ordinary code can't do: addresses, fixed layouts and system calls. Drivers and kernels need the same.

## Permission and marks

A package asks for system code in its `tsootr.toml` (R1901), and the package that is built allows it for its dependencies (R1902):

```toml
[system]
code = true
allow = ["github.com/acme/virtio"]
```

`@system` has two places. On a block, it says that the author has checked what is in it (R1907). On a function, it says that the caller has to make sure of something (R1908). Each has a `Safety:` text (R1912):

```tsootr fragment
/// Writes a byte to the serial port.
fn send(b: Byte) -> () {
    // Safety: 0x3F8 is the first serial port of this machine.
    @system { sys.port_write<UInt8>(0x3F8, b) }
}

/// Safety: `page` came from `take_page`, and nothing uses it any more.
@system
fn give_back(page: sys.PtrMut<Page>) -> () {
    // Safety: the caller answers for `page`, so it can join the free ones.
    @system { page.cast<FreePage>().write(FreePage { next: first_free() }); }
}
```

The body of the second function is ordinary code around a block (R1909). So the dangerous lines stay few and visible, and every other check of the language stays on (R1914).

What ordinary code relies on is listed in R1930 to R1937. A block has to leave it true. Only its author can check that.

System code is for talking to the kernel and to devices, not for speed.

## Addresses and tasks

An address doesn't say who may use the memory, so it isn't `Send` (R1925). The author of a type can promise that it is (R1926):

```tsootr fragment
/// Pages of memory that one task fills and another one reads.
pub struct Pages { first: sys.PtrMut<Byte>, count: Int }

// Safety: a `Pages` is the only owner of its memory, which any thread can
// give back. Only methods with `mut self` write to it.
@system
impl Send for Pages {}
```

## Exact layouts

`@repr(C)` and `@repr(packed)` fix the layout of a struct (R0541). `@repr(C, overlay)` puts all fields at the same place (R1939), for memory that is seen in two ways:

```tsootr fragment
/// A register of a device: one number, or its four bytes.
@repr(C, overlay)
@derive(Plain)
struct Register { whole: UInt32, bytes: [Byte; 4] }

fn byte_of(r: Register, i: Int) -> Byte {
    // Safety: any bytes are right for an array of bytes.
    val all = @system { r.bytes };
    all[i]
}
```

## The order of accesses

A processor and a compiler can change the order of reads and writes, as long as one thread doesn't notice. Devices and other threads do. For a device, use `volatile_read` and `volatile_write` (R1950). For another thread, use atomics (R1953), whose order says what the other one sees (R1954, R1955).

```tsootr fragment
/// Tells a network card that there are packets up to `tail`.
///
/// Safety: `card` is the address of its registers.
@system
fn announce(card: sys.PtrMut<Registers>, tail: UInt32) -> () {
    val at = card.addr() + UInt(sys.offset_of<Registers>("tail"));
    // Safety: the caller answers for `card`. The packets were written before
    // the fence, so the card finds them.
    @system {
        sys.fence(.Release);
        sys.PtrMut<UInt32>.at(at).volatile_write(tail);
    }
}
```

## Testing it

`tsootr test` checks each access to an address in such a package (R1961, R1963), and reports the line:

```text
error: system code read 8 bytes directly behind a block of 64 bytes
  at src/ring.tsr:41:20 in `next_slot`
  at src/ring.tsr:58:13 in `take`
```

It doesn't find everything (R1967).
