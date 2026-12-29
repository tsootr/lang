# The system layer

Code that uses addresses, exact layouts and instructions of the processor: the runtime, drivers and kernels. The [reference](../reference/system-layer.md) explains these rules with examples. Programs without an operating system are in [their own page](26-programs-without-a-system.md), and calls of C in [another](25-calling-c.md).

`std/sys` isn't frozen, and can change with every version. The marks of system code are.

## Permission

### R1901 A package asks for system code

`[system] code = true` in its `tsootr.toml` allows `@system` and `std/sys`.

- Error: E1901

### R1902 The built package allows the system code of others

`allow = ["github.com/acme/virtio"]` in its `[system]` names every package with system code that it depends on, also through other packages. What a dependency needs only for its own tests doesn't count.

- Error: E1901

### R1903 `allow` names only packages with system code

- Error: E1204

### R1904 No argument of a command allows system code

- Why: the same code gives the same result for everyone.

### R1905 A single file can't contain system code

- Error: E1901
- Why: it has no `tsootr.toml`.

### R1906 Only the standard library uses `std/runtime` and `@builtin`

- Error: E1901

## Marks

### R1907 `@system { … }` allows system code

It has a value, like every block. Closures in it belong to it, and functions that are declared in it don't.

### R1908 A `@system` function needs something from its caller

It is called or used as a value only in a `@system` block.

- Error: E1901

### R1909 The body of a `@system` function is ordinary code

It uses `@system` blocks as well.

- Error: E1901
- Why: the dangerous lines stay visible.

### R1910 A `@system` method belongs to a `@system` method of the trait

- Error: E0605

### R1911 `main` can't be `@system`

- Error: E1901

### R1912 Each mark has a `Safety:` text

Before a block or an `impl`, a comment says why it is right. For a block, it can also stand before the statement or the arm that the block is in. The documentation of a function says what the caller has to make sure of.

- Error: E1905

### R1913 A `pub` function with an address is `@system`

This is so when an address is in its signature.

- Error: E1902
- Why: ordinary code never gets an address.

### R1914 System code switches no check off

Types, owners, bounds and overflow are checked in it as everywhere.

### R1915 `tsootr audit --system` lists the marks

It shows the `Safety:` texts of the package and its dependencies.

### R1916 Code that uses `std/sys` is compiled to run

`tsootr run` and `tsootr test` do this by themselves.

- Why: the interpreter has no addresses.

## Addresses

### R1917 `sys.Ptr<T>` and `sys.PtrMut<T>` are addresses

The first is for reading, and the second for writing as well.

| Function | Gives |
|---|---|
| `Ptr.at(n)`, `Ptr.null()` | the address `n`, and 0 |
| `p.addr()`, `p.is_null()` | the number, and whether it is 0 |
| `p.offset(n)` | the address `n` elements further |
| `p.cast<U>()` | the same address, seen as that of a `U` |
| `p.as_mut()`, `p.as_const()` | the same address as the other type |

### R1918 `p.read()` and `p.write(x)` use the memory

They are `@system` methods. They work at every byte, so also for a field of a packed struct.

### R1919 `sys.with_ptr(x, f)` gives the address of a variable

It is valid until `f` ends.

### R1920 `sys.lend_at(at, f)` lends the value at an address

`f` works on the memory itself, and can't keep or destroy the value. The changes stay, also when `f` fails or panics. The caller promises that a valid value is there, and that nothing else uses it until `f` ends.

### R1921 `sys.allocate(size)` gives new memory

Its address is a multiple of 16, and its bytes have no known value. It panics when `size` isn't greater than 0. `sys.free(p, size)` gives the memory back.

### R1922 `sys.static_of<T>()` gives memory that exists once

It has room for one `T`, and is 0 at the start. `sys.local_of<T>()` does the same for each thread.

### R1923 `static_of` can ask for an alignment

`static_of<T>(align: 4096)`, with a power of two up to 4096. Without it, the alignment is that of `T`. Of several calls for the same `T`, the largest counts.

- Error: E1302

### R1924 Values can be seen as bytes

The caller answers for the types.

| Function | Effect |
|---|---|
| `sys.bits_of<T, U>(x)` | gives the bytes of `x` as a `U` of the same size |
| `sys.set_bits<T, U>(x, bits)` | writes bytes into `x` without destroying its old value |
| `sys.forget(x)` | ends `x` without destroying it |
| `sys.destroys<T>()` | says whether something happens when a `T` is destroyed |
| `sys.copy_bytes(to, from, n)` | copies `n` bytes |

## Addresses and tasks

### R1925 An address isn't `Send`

Neither is a type that contains one.

- Error: E0902
- Why: an address doesn't say who may use the memory.

### R1926 `@system impl Send` makes a type with addresses `Send`

It stands in the module that declares the type. Its author promises that another task can use and destroy the value, and that several tasks can read it at the same time.

- Error: E0609

### R1927 The promise is only about the addresses

The other fields are still `Send`, and so is the type that an address points to. For a type parameter this needs a bound: `@system impl<T: Send> Send for Shared<T> {}`.

- Error: E0609

### R1928 An `impl` of `Send` has no other bounds

It has only `Send` and those of the type itself.

- Error: E0609
- Why: it is for every type with this name.

### R1929 The number of an address is `Send`

`p.addr()` is a `UInt` like any other. A type that keeps an address keeps it as a `Ptr` or `PtrMut`, so that R1925 sees it.

## What system code leaves true

Ordinary code relies on these rules. They hold when a `@system` block ends, also by a panic, and the compiler can't check them.

### R1930 Every value is valid for its type

A `Bool` is 0 or 1, a `Str` is UTF-8, and an enum has one of its variants.

### R1931 Every value has one owner and is destroyed at most once

### R1932 Nothing else uses a value that is being changed

### R1933 Memory is given back once, with its size

It isn't used afterwards.

### R1934 An address from `with_ptr` isn't kept

### R1935 Threads share memory only through atomics or a lock

The same holds for several processors.

### R1936 A task goes on only after its registers are saved

A lock protects it until then.

### R1937 Code of an interrupt doesn't allocate or wait

It doesn't wait for a lock that the interrupted code may hold.

### R1938 A field that a block relies on is private

- Why: its module is then all that has to be reviewed.

## Layout

### R1939 `@repr(C, overlay)` puts all fields at the start

Like a `union` in C. The size is that of the largest field, rounded up to a multiple of the largest alignment. It is allowed only in a package with system code.

- Error: E1901

### R1940 The fields of an overlay have a fixed layout and no `Drop`

- Error: E1301
- See: R0542
- Why: nothing says which field was written.

### R1941 An overlay has no `invariant`

- Error: E1301

### R1942 An overlay is written with one field

`Word { whole: 5 }`. The bytes that this field doesn't have are 0.

- Error: E0210

### R1943 Assigning to a field of an overlay changes only its bytes

### R1944 The fields of an overlay are one place

A call can't change two of them.

- Error: E0311

### R1945 Reading a field of an overlay is system code

A pattern reads it as well.

- Error: E1901
- Why: the bytes may be no value of its type.

### R1946 An overlay can derive only `Plain` and `Copy`

- Error: E1301
- Why: the others would read every field.

### R1947 `sys.size_of<T>()` and `sys.align_of<T>()` give bytes

For a type with a fixed layout they are constants, which can be a length. A constant can't need those of another type.

- Error: E1302

### R1948 `sys.offset_of<T>("field")` says where a field starts

It is a constant. `T` is a struct with a fixed layout, and the name is a text without values.

- Error: E0201, E0204, E0410

### R1949 There are no fields of single bits

- Why: their order depends on the compiler of C. `<<`, `&` and `|` say which bits are meant.

## Order of accesses

### R1950 `volatile_read` and `volatile_write` are one access each

The compiler doesn't remove, repeat, split or join them. Those of a thread happen in the order in which they are written.

### R1951 What a volatile access can read

`T` is `Plain`, has a fixed layout, and has 1, 2, 4 or 8 bytes. The address is a multiple of the size.

- Error: E0604, E1302

### R1952 A volatile access says nothing to other threads

### R1953 The atomic operations

`sys.atomic_load`, `atomic_store`, `atomic_swap`, `atomic_add` and `atomic_compare_swap` work at an address that is a multiple of the size.

### R1954 An atomic operation has an order

It is the last argument, is known during compilation, and is `.Sequential` when it is left out.

| Order | Meaning |
|---|---|
| `.Relaxed` | one step, which says nothing about other memory |
| `.Acquire` | what comes later in this thread stays after this read |
| `.Release` | what comes earlier in this thread stays before this write |
| `.AcquireRelease` | both |
| `.Sequential` | both, and all threads see these operations in the same order |

### R1955 `.Acquire` sees what came before a `.Release`

A thread that reads with `.Acquire` what another wrote with `.Release` sees everything that the other one wrote before.

### R1956 A load has no `.Release`, and a store no `.Acquire`

`.AcquireRelease` is for neither.

- Error: E1302

### R1957 A `compare_swap` that finds another value only reads

The writing part of its order has no effect then.

### R1958 `sys.fence(order)` orders the accesses around it

Volatile ones too. It can't have `.Relaxed`.

- Error: E1302

### R1959 `sys.compiler_fence(order)` orders only for the compiler

This is enough between a thread and an interrupt on the same processor.

### R1960 `Atomic<T>` of `std/sync` is always `.Sequential`

## Checks in tests

### R1961 `--sys-check` checks each access to an address

`tsootr test` has it on in a package with system code, and `--no-sys-check` turns it off. In other packages and for `tsootr run` it is off, and `--sys-check` turns it on. `tsootr build` doesn't have it.

### R1962 The check includes all system code of the program

It includes dependencies and the standard library.

### R1963 What the check finds

An access outside a block, after `free`, after the end of `with_ptr`, or below the address 4096. A second `free`, or one with another size. An atomic or volatile access at an address that isn't a multiple of the size.

### R1964 The check knows the memory of the program

These are `sys.allocate`, `sys.with_ptr`, `sys.static_of` and ordinary values. Memory from elsewhere is allowed as a whole.

### R1965 `sys.mark_free` and `sys.mark_used` divide memory for the check

A package that divides memory itself says with them what is in use. Only whole groups of 8 bytes are marked, at addresses that are multiples of 8. Without the check, they do nothing.

### R1966 A mistake that the check finds ends the program

No `drop` and no `defer` runs. A test counts as failed, and the others still run.

- Why: memory may already be wrong.

### R1967 The check doesn't find everything

It misses two threads that use memory at the same time, bytes that were never written, and a wrong address in another block. A block that was given back is used again after 16 MB more were.

## Libraries of the system

### R1968 System code can load a library while the program runs

`sys.Library`, the type `extern fn(…) -> R` and `@extern_callback(c)` are for drivers, such as those of a GPU.

- Planned: with `std/gpu`.
