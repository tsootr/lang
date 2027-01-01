# Names, statements and scopes

How a program is written down and how things in it are named. This page explains the rules and shows one example for each idea. The exact rules are in [names](../rules/01-names.md) (`R01xx`). To learn the subject from the beginning, read [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md) of the book.

## Statements

A statement ends with `;` (R0103). One that ends with a block doesn't need it, because the `}` already shows the end (R0104). A declaration always has its `;`, also after a block (R0105).

The last expression of a block, without `;`, is the value of the block (R0106). With `;`, the value is `()` (R0107). Where nobody expects a value, both are allowed (R0108).

```tsootr
val size = { val side = 3; side * side };
fn greet() -> () with Stdio { println("size {size_of(2)}") }
fn size_of(side: Int) -> Int { side * side }
greet();
println(size);
// Output:
// size 4
// 9
```

Commas separate the parts of a list, and one may follow the last part (R0109, R0110). `tsootr fmt` writes the one accepted layout (R0102).

## The style of a name

The style of a name says what it names, and the compiler checks it (R0113):

| Style | Used for |
|---|---|
| `UpperCamel` | types, traits, variants, type parameters |
| `snake_case` | functions, variables, parameters, fields, modules |
| `SCREAMING_SNAKE` | constants |

A `val` is a constant only outside functions. Inside, it is a variable, whatever its value is (R0114).

`_` at the start says that nothing uses the name (R0116). `_` alone drops a value (R0117). A reserved word can name a method or a field, where the `.` before it shows what it is (R0118, R0119).

## Variables

| | assign again | change what is inside |
|---|---|---|
| `val` | no (R0123) | no (R0125) |
| `mut` | yes | yes |
| parameter | no | no |
| parameter with `mut` or `own` | yes (R0124) | yes |
| constant | no | no (R0127) |

`val` covers everything that can be reached from the variable. The exceptions are the types that guard their value while the program runs, such as `Mutex` and `CheckedPtr` (R0126).

An assignment never declares anything, so a mistyped name is an error (R0128).

```tsootr compile_fail E0122
mut total = 1;
totl = 2;
```

### Types that are left out

A variable takes the type of its value (R0130), and later uses complete it (R0131). When nothing does, the type has to be written (R0132). Some uses can't wait for a later one, such as `.name` (R0133). Signatures and fields always write their types (R0134), so nobody has to read a body to use a function.

```tsootr
mut names = [];
names.push("Ann");
println(names);
// Output: [Ann]
```

## Scopes

A variable exists from the end of its declaration to the end of its block (R0135). A name that is still visible in the same function can't be declared again (R0136), but two blocks beside each other can use the same name (R0137).

```tsootr compile_fail E0123
val count = 1;
if count > 0 { val count = 2; }
```

The prelude is different: a declaration may hide one of its names (R0138). When this leads to a mistake, the error says so (R0139).

A name is looked up from the inside outwards: in the blocks, in the module with its imports, and then in the prelude (R0142).

Outside functions there are only constants, computed during compilation (R0140, R0141). Tsootr has no global variables.

## The entry point

A program starts with `main` (R0145). It returns nothing (R0146), but it may fail, which prints the error and ends the process with status 1 (R0147). It can ask for the arguments of the command line (R0148).

```tsootr
fn main(args: List<Str>) -> () { println("{args.len()} arguments"); }
// Output: 0 arguments
```

What the program may do with the world is decided by the `with` clause of `main` (R0150).
