# Layout

How `tsootr fmt` writes code ([R0102](01-names.md#r0102-there-is-one-layout)). There are no options, and no comment turns it off.

## What it does to a file

### R3101 A level is 4 spaces

What is between brackets that have lines of their own is indented one level more than the brackets. A tab stands only in texts and comments.

### R3102 A line has at most 100 characters

This holds where a line can end. A name, a text or a comment is never divided, so a line can be longer.

### R3103 Lines end without spaces

Each line ends with a line feed, also in a file that had the line ends of Windows. The last line of a file has one, and no blank line follows it.

- Except: R3147, for spaces in a text

### R3104 A file with a syntax error isn't changed

Its errors are reported.

### R3105 The layout doesn't depend on how the code was laid out

Only comments, blank lines, and the order of statements and declarations are taken from the file.

- Why: two people who write the same code get the same file.

### R3106 Formatting changes only spaces, commas and the order of imports

A comma is added or removed only behind the last part of a list and behind an arm. The code has the same tree as before.

### R3107 One blank line stays

It can stand between declarations, statements, arms, comments and the parts of a list. Several in a row become one.

### R3108 Some blank lines are removed

They are those at the start and at the end of a block or a list, and those between the documentation of a declaration and the declaration.

### R3109 A blank line follows the imports

It also stands between two groups of imports (R3142).

## Comments

### R3110 A comment on a line of its own stays there

It is indented like what follows it.

### R3111 A comment behind code stays behind it

A `// …` ends its line, so the code around it is laid out on several lines.

### R3112 Comments behind code stand in one column

In lines that follow each other and all have one, they begin two spaces behind the longest code.

### R3113 A `/* … */` stays where it is

It has a space on each side, and none behind `(`, `[` and `<`. One at the start of a line stays before the code that follows it on this line.

### R3114 The text of a comment is never changed

Only the spaces at its end are removed.

## Spaces

### R3115 A space stands on both sides of an operator between two values

This holds for `=`, `=>`, `->`, the `|` between patterns and the `@` in `n @ 1..9` as well.

- Except: R3119

### R3116 A space follows `,`, `:` and `;`

None stands before them.

### R3117 No space stands inside `( )`, `[ ]` and `< >`

There is also none before them where they belong to what is before them: `f(x)`, `xs[0]`, `List<Int>`, `fn(x) => x`. This holds for a name that is a reserved word, too: `child.spawn()`.

### R3118 A space stands inside `{ }` on one line

`{}` and the list of an import have none: `import std/fs.{File, Path};`.

### R3119 No space stands around `.`, `?.`, `..` and `..=`

There is also none behind an operator with one value, such as `-x`, `!done` and `&list`, behind the `@` of an attribute, and in the path of an import.

### R3120 A space stands between two words

`.Red` counts as a word: `return .Red`.

## Where lines end

### R3121 A form is on one line if it fits

Otherwise it is broken: its lines end at all places that the rules below name. What is around is decided first, and what is inside then has its own chance to fit. A form that contains a `// …`, or something that is always broken, is broken too.

### R3122 A broken list has a line for each part

A comma stands behind each part, also behind the last one, and the closing bracket has a line of its own:

```tsootr fragment
val user = User.new(
    name: "Ada",
    email: "ada@example.com",
);
```

This holds for arguments, parameters, type arguments, tuples, lists, maps, fields, variants and patterns.

### R3123 A broken list of numbers fills its lines

It is a list of numbers and bytes only. A line ends where the next one doesn't fit, or behind a comment.

### R3124 A blank line between two parts breaks a list

### R3125 The last argument can have the ends of the lines

If it is a closure with a block or a text with several lines, the arguments stay on the line, and only the last one is broken. This also holds for a struct literal, a list, a map or a call that is the only argument:

```tsootr fragment
items.each(fn(item) -> () {
    println(item.name);
});
```

- Except: R3111

### R3126 A tuple with one part keeps its comma

`(a,)` is a tuple, and `(a)` is not.

### R3127 Attributes and invariants break a struct or an enum

This means attributes of a field or a variant, and `invariant`.

### R3128 The body of a declaration is always broken

This holds for functions with a block, `subscript`, `derive`, tests, `bench` and `fuzz`. A body without anything is `{}`.

### R3129 Another block is on one line if one statement is in it

It has to fit: `if done { return; }`.

### R3130 The branches of an `if` are all on one line, or none is

### R3131 Members and arms have lines of their own

This holds for `impl`, `trait`, `test group`, `match` and `select`.

- Except: R3133

### R3132 A comma follows an arm

None follows an arm that ends with a block.

### R3133 A `catch` with one arm can be on one line

`x catch { e => "{e}" }`

### R3134 A line begins with the operator

Where operators of the same level don't fit on one line, a line ends before each of them:

```tsootr fragment
val ready = config.loaded
    && pool.size() > 0
    && !shutting_down;
```

### R3135 A line begins with the `|` between patterns

Where they don't fit on one line, a line ends before each `|`.

### R3136 Three calls or more have a line each

This holds where calls behind each other don't fit on one line. Fields before the first call stay on the first line. One or two calls stay together, and their arguments are broken instead:

```tsootr fragment
val names = self.users
    .iter()
    .filter(fn(u) => u.active)
    .map(fn(u) => u.name)
    .collect();
```

### R3137 The first call stays with a short name

The name has at most four characters, or begins with a capital letter, as in `Router.new()`.

### R3138 `fails` and `with` stay on the line of the function

This holds if they fit and there is no other clause.

### R3139 Otherwise each clause has a line

This holds for all clauses of a function with `where`, `requires` or `ensures`. What follows the words begins in one column, and the `{` has a line of its own:

```tsootr fragment
fn pay(mut from: Account, amount: Money) -> ()
    fails    PayError
    requires amount > 0
{
```

### R3140 `=> value;` follows the function on its line

### R3141 Each attribute of a declaration has a line

It stands above the declaration, behind its documentation. The attributes of a field, a parameter or a variant stand before it on the same line. `@{ … }` always has a line of its own.

## Imports

### R3142 Imports stand in three groups

First come those of the standard library, then those of other packages, and then those of the package itself, which begin with `~`.

### R3143 A group is sorted by path

A module comes before those in it, and an import without a list before one with a list.

### R3144 The names in an import are sorted

Capital letters count only between names that are otherwise the same.

### R3145 A comment above an import moves with it

The comments above the first import stay at the top of the file.

### R3146 An import that nothing uses stays

It is an error (R1216). It is planned that `tsootr fix` removes it.

- Why: the formatter looks at one file and doesn't know what a name means.

## What is never changed

### R3147 Texts are never changed

This holds for texts with a tag as well, such as `html"…"`.

- Why: the spaces in a text are a part of its value.

### R3148 The code in a `quote` isn't changed

- See: R1337
