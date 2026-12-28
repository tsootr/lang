# Compile-time code and attributes

Code that runs while the program is compiled. This page explains the rules and shows one example for each idea. The exact rules are in [compile-time code and attributes](../rules/13-compile-time.md) (`R13xx`). To learn the subject from the beginning, read [chapter 15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md) of the book.

## `comptime`

The value of a constant is computed during compilation (R1301), by ordinary functions (R1303):

```tsootr
fn squares(n: Int) -> List<Int> => (0..n).map(fn(i) => i * i).collect();
val TABLE: List<Int> = squares(5);
fn at(i: Int) -> Int => TABLE[i];
println("{at(3)} {comptime squares(3).len()}");
// Output: 9 3
```

Such code can't have a capability, and has a budget of steps (R1305). A panic in it is an error of the compiler (R1309), which `comptime assert` uses (R1306):

```tsootr compile_fail E1302
fn buffer(comptime size: Int) -> Int {
    comptime assert(size > 0, "size must be positive");
    size
}
fn main() -> () { println(buffer(0)); }
```

A constant contains nothing that changes or is destroyed (R1311).

## Types as values

In compile-time code, a type is a value that tells what it consists of (R1316, R1318):

```tsootr
struct User { id: Int, name: Str }
comptime fn columns(t: Type) -> List<Str> => t.fields().map(fn(f) => "{f.name}: {f.ty}");
println(comptime columns(User));
// Output: [id: Int, name: Str]
```

A running program has no such values (R1317).

## Derives

A derive writes `impl` blocks for a type (R1325, R1329). `quote` contains the code, and `{…}` without a space inserts a value (R1337):

```tsootr
trait Columns { fn columns() -> List<Str>; }
derive Columns(ty: Type) -> Impl {
    val names = ty.fields().map(fn(f) => f.name);
    quote { impl Columns for {ty} { fn columns() -> List<Str> => {names}; } }
}
@derive(Columns)
struct Customer { id: Int, name: Str }
println(Customer.columns());
// Output: [id, name]
```

The code is checked like any other (R1330), and `tsootr expand` shows it. A derive reads the attributes that it names in `attrs` (R1353, R1356):

```tsootr
trait Labels { fn labels() -> List<Str>; }
derive Labels(ty: Type) -> Impl attrs { label: Str = "?" } {
    val all = ty.fields().map(fn(f) => f.attr("label"));
    quote { impl Labels for {ty} { fn labels() -> List<Str> => {all}; } }
}
@derive(Labels)
struct Product { @label("Number") id: Int, name: Str }
println(Product.labels());
// Output: [Number, ?]
```

## Attributes

An attribute stands before a declaration, and has a value or none (R1341, R1342). One that nothing reads is an error (R1345), so a typing mistake is found:

```tsootr compile_fail E1301
@inlin
fn add(a: Int, b: Int) -> Int => a + b;
```

R1347 lists those that the compiler reads.

## Template literals

A tag before a text gives its format the text and the values separately (R1358, R1359). So `html` and `sql` escape every value, and find mistakes in the text during compilation. The result isn't a `Str` (R1363). [std/template](https://github.com/tsootr/std-docs/blob/main/template.md) says how to write a format.
