# The errors of Tsootr

Every error that the compiler reports: what it means, what the message looks like, and how to repair the program. `tsootr explain E0302` prints the same page. Each one names the [rules](../rules/README.md) that the program breaks.

How a page is built is in the [conventions](../conventions.md). To add an error, start with the [template](template.md).

## Text of a program

What the text of a program can get wrong before its meaning is looked at.

- [E0001](E0001.md) A construct of another language
- [E0002](E0002.md) The code doesn't follow the grammar
- [E0003](E0003.md) The compiler can't do this yet

## Names

The rules are in [names](../rules/README.md#names).

- [E0120](E0120.md) Something that can't change is changed
- [E0121](E0121.md) A name is used where it isn't visible
- [E0122](E0122.md) An assignment to an unknown name
- [E0123](E0123.md) A visible name is declared again
- [E0124](E0124.md) An unknown name
- [E0125](E0125.md) `main` has a wrong form
- [E0126](E0126.md) A name has the wrong style

## Types and expressions

Most of the rules are in [expressions](../rules/README.md#expressions), [functions](../rules/README.md#functions), [structs, enums and methods](../rules/README.md#types), [literals, numbers and operators](../rules/README.md#numbers-and-operators) and [generics](../rules/README.md#generics).

- [E0201](E0201.md) A value has another type than expected
- [E0202](E0202.md) A `match` doesn't cover every value
- [E0203](E0203.md) The arguments don't fit the parameters
- [E0204](E0204.md) The type has no such field, variant or method
- [E0205](E0205.md) Something that isn't a function is called
- [E0206](E0206.md) The `else` block of a `guard` reaches its end
- [E0207](E0207.md) `break`, `continue` or `return` in a wrong place
- [E0208](E0208.md) A pattern has to match every value
- [E0209](E0209.md) The alternatives of a pattern bind different names
- [E0210](E0210.md) The fields of a literal or a pattern don't fit
- [E0211](E0211.md) An argument and its parameter disagree about `&`
- [E0212](E0212.md) `yield` is missing, or in a wrong place
- [E0215](E0215.md) A label of a loop outside the closure
- [E0216](E0216.md) A type contains itself
- [E0217](E0217.md) A format specifier doesn't fit
- [E0218](E0218.md) Nothing says what the type is
- [E0219](E0219.md) A number doesn't fit its type
- [E0220](E0220.md) An arm or an alternative can never match
- [E0221](E0221.md) A pattern has the name of a constant
- [E0222](E0222.md) A result that must be used is ignored

## Memory

The rules are in [owning and borrowing](../rules/README.md#memory) and [the life of a value](../rules/README.md#life-of-a-value).

- [E0301](E0301.md) A variable is used after its value was moved
- [E0302](E0302.md) A value is moved before its last use
- [E0303](E0303.md) A borrowed value is given away
- [E0304](E0304.md) A variable without a value, or a second value for a `val`
- [E0305](E0305.md) A closure or a task changes a variable that it copied
- [E0310](E0310.md) A value is changed while it is borrowed
- [E0311](E0311.md) One variable for two `mut` parameters
- [E0312](E0312.md) A function with `@no_alloc` can allocate

## Functions

The rules are in [functions](../rules/README.md#functions).

- [E0410](E0410.md) A value isn't known during compilation
- [E0411](E0411.md) A `comptime` parameter has a wrong type
- [E0412](E0412.md) A call with `@tailrec` can't be a jump

## Traits and generics

The rules are in [traits](../rules/README.md#traits), [generics](../rules/README.md#generics) and [built-in types](../rules/README.md#built-in-types).

- [E0601](E0601.md) Several methods or implementations fit
- [E0602](E0602.md) `copy` or `drop` outside its trait, or a call of `drop`
- [E0603](E0603.md) `@derive(Show)` on a type with data
- [E0604](E0604.md) A type doesn't implement a trait
- [E0605](E0605.md) An implementation doesn't match its trait
- [E0606](E0606.md) Two implementations of a trait for one type
- [E0607](E0607.md) An implementation in a wrong module
- [E0608](E0608.md) A method that a trait type can't call
- [E0609](E0609.md) A type can't be `Plain`

## Failing functions

The rules are in [errors](../rules/README.md#errors).

- [E0701](E0701.md) A call that can fail isn't handled
- [E0702](E0702.md) An error doesn't fit the error set
- [E0703](E0703.md) No single error type has this variant

## Tasks

The rules are in [tasks](../rules/README.md#tasks).

- [E0901](E0901.md) Two tasks use a variable that one of them changes
- [E0902](E0902.md) A value that isn't `Send` goes to another task
- [E0903](E0903.md) A `spawn`, `Task` or `Spawner` in a wrong place
- [E0904](E0904.md) A wrong arm of a `select` or statement of a `race`

## Capabilities

The rules are in [capabilities](../rules/README.md#capabilities).

- [E1001](E1001.md) A capability is missing
- [E1002](E1002.md) `with` on an `impl` that can't have it
- [E1003](E1003.md) `with` on a test without `@integration`

## Modules and packages

The rules are in [modules and packages](../rules/README.md#modules).

- [E1201](E1201.md) A package imports itself by its name
- [E1202](E1202.md) An item or a field isn't visible here
- [E1203](E1203.md) `readonly`, `opaque` or `helper` is missing, or can't stand here
- [E1204](E1204.md) `tsootr.toml` isn't valid
- [E1205](E1205.md) An unknown package in an import
- [E1206](E1206.md) An import of a module that doesn't exist
- [E1207](E1207.md) An import of an item that doesn't exist
- [E1208](E1208.md) An unused import
- [E1209](E1209.md) Modules import each other in a cycle
- [E1210](E1210.md) A name is declared twice
- [E1211](E1211.md) An import needs a name with `as`

## Compile time

The rules are in [compile-time code and attributes](../rules/README.md#compile-time).

- [E1301](E1301.md) A wrong attribute
- [E1302](E1302.md) Code fails during compilation
- [E1303](E1303.md) Code takes too many steps during compilation
- [E1304](E1304.md) A constant of a type that can't be one
- [E1305](E1305.md) A constant needs its own value
- [E1306](E1306.md) A derive gives wrong code
- [E1307](E1307.md) Something of compile time in a running program
- [E1308](E1308.md) A template literal is wrong for its format
- [E1309](E1309.md) A file can't be put into the program

## Formats

The rules are on the pages of [std/html](../std/html.md), [std/wire](../std/wire.md) and [std/regex](../std/regex.md).

- [E1401](E1401.md) Malformed HTML
- [E1402](E1402.md) A value that can't be shown in HTML
- [E1403](E1403.md) A value inside a script, a style or an event
- [E1404](E1404.md) A text where a `Url` is needed
- [E1405](E1405.md) A component is called with wrong attributes or slots
- [E1501](E1501.md) A change that breaks a wire format
- [E1601](E1601.md) A regular expression isn't valid

## Contracts

The rules are in [contracts](../rules/README.md#contracts).

- [E1701](E1701.md) A contract has an effect
- [E1702](E1702.md) A contract changes or takes a parameter
- [E1703](E1703.md) A contract calls itself
- [E1704](E1704.md) An implementation adds `requires` clauses

## System code and C

The rules are in [the system layer](../rules/README.md#system-layer), [calling C](../rules/README.md#calling-c) and [programs without an operating system](../rules/README.md#programs-without-a-system).

- [E1901](E1901.md) System code without permission
- [E1902](E1902.md) A type of the system layer in a public signature
- [E1905](E1905.md) System code without a `Safety:` text
- [E1906](E1906.md) The target doesn't have what the program uses
- [E1907](E1907.md) A wrong `@supplies`, or a missing one
- [E1908](E1908.md) A wrong `@interrupt` function
- [E1903](E1903.md) `@extern` or `@blocking` in a wrong place
- [E1904](E1904.md) A type that C can't take
