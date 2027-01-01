# Errors about compile-time code and attributes

The rules are in [compile-time code and attributes](../rules/13-compile-time.md).

### E1301

An attribute that nothing reads, an attribute written twice on one declaration, a missing required attribute, or an attribute value of the wrong type. A name in `msg` or `source` that isn't a field of the struct or variant, or one of these attributes on a field or on a whole enum. In a derive, a call of `attr` or `has_attr` with a name that the `attrs` clause doesn't declare. Such a call outside the body of a derive is an error too. Also a struct with [`@repr(C)` or `@repr(packed)`](../rules/05-types.md#layout) that has a field whose layout isn't fixed.

```text
error[E1301]: unknown attribute `staus` on variant `NotFound`
```

- Rules: R0520, R0523, R0546, R0547, R0548, R0743, R0745, R0747, R0748, R1328, R1341, R1343, R1345, R1346, R1347, R1351, R1353, R1354, R1355, R1357, R1940, R1941, R1946, R2434, R2435, R2436
- Example: [chapter 15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#attributes-read-by-derives)

### E1302

Code that runs during compilation panicked or failed. A failed `comptime assert` is reported at the call that gave the wrong value. Or a constant needs the size of a type whose layout the compiler chooses. It is also the error for an order that an atomic operation (R1956) can't have.

```text
error[E1302]: SIZE must be positive
  --> src/main.tsr:12:13
  note: checked in `fold_blocks` with SIZE = 0
```

- Rules: R0141, R0427, R1306, R1309, R1322, R1338, R1339, R1740, R1923, R1947, R1951, R1956, R1958, R2332, R2534, R2635

### E1303

Code that runs during compilation took more steps than the budget allows. It may never end, or it needs too much memory, because a large text or list counts as many steps. If it only needs more time, raise `comptime_steps` in `tsootr.toml`.

```text
error[E1303]: the value of `TABLE` took more than 10000000 steps
```

- Rules: R1305

### E1304

A constant has a type whose values can change, are destroyed, or keep a capability. Or its value is a chain of more than 1000 values inside each other.

```text
error[E1304]: a constant can't hold a `CheckedPtr<Int>`
```

Create the value while the program runs, and pass it to the functions that need it.

- Rules: R1311, R1312

### E1305

The value of a module-level `val` needs the value itself. Or a `comptime` expression does, or it needs more than 100 others inside each other, as in a function that calls itself with another `comptime` argument without end.

```text
error[E1305]: the value of `A` depends on itself
```

- Rules: R1314, R1315

### E1306

A derive returned code that doesn't parse, or code other than `impl` blocks. Or a derive isn't declared as `derive Name(ty: Type) -> Impl`.

```text
error[E1306]: the derive `Columns` returned code that isn't an `impl` block
```

`tsootr expand` prints the code.

- Rules: R1325, R1329, R1336

### E1307

Code that runs in the program uses a type as a value, contains a `quote`, or uses a `comptime fn` or a function that takes types. All of these exist only during compilation.

```text
error[E1307]: `field_names` runs only during compilation
```

Write `comptime` before the call, or give the result a name with a module-level `val`.

- Rules: R1313, R1317, R1340

### E1308

The text of a template literal is wrong for its format. The message comes from the format, and the position is the place in the literal that it names.

```text
error[E1308]: `<b>` is never closed
```

- Rules: R1359

### E1309

`comptime.embed_file` or `comptime.embed_bytes` can't put a file into the program: the path isn't a string literal without values, the package has no such file, or `embed_file` names a file that isn't UTF-8 text.

```text
error[E1309]: the package has no file `sql/shema.sql`
  help: the path starts at the directory of `tsootr.toml`
```

- Rules: R1304
