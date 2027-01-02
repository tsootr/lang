# The rules of Tsootr

Every rule of the language, each with a number and a page. A rule is stated there and nowhere else: the [reference](../reference/README.md) explains the rules, the [errors](../errors/README.md) say what to do when one is broken, and both name the rule by its number. Where another page disagrees with a rule, the rule is right.

How a page is built, and what of it is binding, is in the [conventions](../conventions.md). To add a rule, start with the [template](template.md).

## Names

How the text of a program is divided into statements, how things are named, and where a name can be used. The [reference](../reference/README.md#names) explains these rules with examples. Which tokens and forms exist is in the [grammar](../reference/README.md#grammar).

### Names / Source files

- [R0101](R0101.md) A source file is UTF-8 text
- [R0102](R0102.md) There is one layout

### Names / Statements

- [R0103](R0103.md) A statement ends with `;`
- [R0104](R0104.md) A statement that ends with a block needs no `;`
- [R0105](R0105.md) A declaration ends with `;` also after a block
- [R0106](R0106.md) The value of a block is its last expression
- [R0107](R0107.md) A block that ends with `;` has the value `()`
- [R0108](R0108.md) Where `()` is expected, the last `;` may be left out
- [R0109](R0109.md) Commas separate the parts of a list
- [R0110](R0110.md) A comma may follow the last part
- [R0111](R0111.md) The comma after an arm with a block is optional

### Names / Identifiers

- [R0112](R0112.md) An identifier has letters, digits and `_`
- [R0113](R0113.md) The style of a name says what it names
- [R0114](R0114.md) What a function declares is a variable
- [R0115](R0115.md) Four cases and the tags of templates are in lower case
- [R0116](R0116.md) A name that starts with `_` is unused on purpose
- [R0117](R0117.md) `_` alone discards a value
- [R0118](R0118.md) A reserved word isn't an identifier
- [R0119](R0119.md) A reserved word can name a function, a method or a field

### Names / Variables

- [R0120](R0120.md) `val` and `mut` declare a variable
- [R0121](R0121.md) A declaration has a value or a type
- [R0122](R0122.md) A declaration without a value declares one name
- [R0123](R0123.md) Only what is declared as changing is assigned again
- [R0124](R0124.md) A parameter with `mut` or `own` can be assigned
- [R0125](R0125.md) Nothing inside a `val` changes
- [R0126](R0126.md) A type that guards its value changes it through a `val`
- [R0127](R0127.md) Nothing inside a constant changes
- [R0128](R0128.md) Only a declared variable can be assigned
- [R0129](R0129.md) Only a variable or a part of one can be assigned
- [R0130](R0130.md) A variable has the type of its value
- [R0131](R0131.md) Later uses complete a type
- [R0132](R0132.md) A type that nothing decides is an error
- [R0133](R0133.md) Some uses need the type at once
- [R0152](R0152.md) The parts of an expression are looked at from left to right
- [R0153](R0153.md) A result that nothing uses can be `()`
- [R0134](R0134.md) Signatures and fields write their types

### Names / Scopes

- [R0135](R0135.md) A variable exists until the end of its block
- [R0136](R0136.md) A visible name of the function can't be declared again
- [R0137](R0137.md) Blocks beside each other can use the same name
- [R0138](R0138.md) A declaration can hide a name of the prelude
- [R0139](R0139.md) An error says what a name hides
- [R0140](R0140.md) Outside functions there is only `val`
- [R0141](R0141.md) The value of a constant is computed at compile time
- [R0142](R0142.md) Where a name is looked up
- [R0143](R0143.md) A name that isn't found is an error
- [R0144](R0144.md) A name must refer to the right kind of thing

### Names / The entry point

- [R0145](R0145.md) A program starts with `main`
- [R0146](R0146.md) `main` returns nothing
- [R0147](R0147.md) `main` may fail
- [R0148](R0148.md) `main` takes nothing or the arguments
- [R0149](R0149.md) `main` is an ordinary function
- [R0150](R0150.md) `main` holds the capabilities of the program
- [R0151](R0151.md) `main` names only standard capabilities

## Expressions

What an expression gives, in which order its parts are computed, and how conditions, patterns and loops work. The [reference](../reference/README.md#expressions) explains these rules with examples. The operators are in [literals, numbers and operators](#numbers-and-operators).

### Expressions / Values

- [R0201](R0201.md) Control flow gives values
- [R0202](R0202.md) What leaves a place has the type `Never`

### Expressions / Order

- [R0203](R0203.md) Parts are computed from left to right
- [R0204](R0204.md) Arguments and fields are computed as they are written
- [R0205](R0205.md) Default values are computed last
- [R0206](R0206.md) Some right sides are computed only when they are needed
- [R0207](R0207.md) An assignment computes its place first
- [R0208](R0208.md) `x += e` computes `e` before it reads `x`

### Expressions / Conditions

- [R0209](R0209.md) A condition is a `Bool`
- [R0210](R0210.md) The branches of an `if` have braces
- [R0211](R0211.md) An `if` that is used as a value has an `else`
- [R0212](R0212.md) An `if` without `else` has the value `()`
- [R0213](R0213.md) The branches of an `if` have one type

### Expressions / Pattern tests

- [R0214](R0214.md) `is` tests a pattern and gives a `Bool`
- [R0215](R0215.md) The names of a test exist where it is true
- [R0216](R0216.md) The names of a test don't exist elsewhere
- [R0217](R0217.md) `&` lets a pattern change the value
- [R0218](R0218.md) The place after `&` can change
- [R0219](R0219.md) The place stays borrowed as long as its names are used

### Expressions / `guard`

- [R0220](R0220.md) `guard` runs its `else` when the condition is false
- [R0221](R0221.md) The `else` of a `guard` leaves the block around it
- [R0222](R0222.md) The names of a `guard` exist until the end of the block

### Expressions / `match`

- [R0223](R0223.md) A `match` covers every value
- [R0224](R0224.md) An arm with a guard may not match
- [R0225](R0225.md) An arm that can never run is an error
- [R0226](R0226.md) The first arm that matches runs
- [R0227](R0227.md) Cases in patterns need no variant name
- [R0228](R0228.md) An arm has an expression or a block
- [R0229](R0229.md) The arms of a `match` have one type

### Expressions / Patterns

- [R0230](R0230.md) What a pattern matches
- [R0231](R0231.md) A pattern names every field or ends with `..`
- [R0232](R0232.md) The fields in a pattern are visible
- [R0233](R0233.md) A struct without fields is matched through its module
- [R0234](R0234.md) A pattern can leave out type arguments
- [R0235](R0235.md) The length of an array is known
- [R0236](R0236.md) A name in a pattern is a new variable
- [R0237](R0237.md) A pattern that tests doesn't have the name of a constant
- [R0238](R0238.md) Some places need a pattern that always matches
- [R0239](R0239.md) Alternatives have the same names
- [R0240](R0240.md) A name can stand for different parts in the alternatives
- [R0241](R0241.md) After `is`, such a name is a copy

### Expressions / Loops

- [R0242](R0242.md) `for` goes through an `Iterable`
- [R0243](R0243.md) `for x in xs` borrows the collection
- [R0244](R0244.md) `for mut x in xs` changes the elements in place
- [R0245](R0245.md) `for x in own xs` takes the elements out
- [R0278](R0278.md) `for x in it` takes an iterator
- [R0246](R0246.md) `for mut` over another value has a variable
- [R0247](R0247.md) The variable of a loop is assigned only with `mut`
- [R0248](R0248.md) A loop over a map gives the key and the value
- [R0249](R0249.md) The keys of a map don't change in a loop
- [R0250](R0250.md) One name for an entry of a map is a copy
- [R0251](R0251.md) One name for an entry can't be `mut`
- [R0252](R0252.md) `while` tests before each pass
- [R0253](R0253.md) `loop` repeats until something leaves it
- [R0254](R0254.md) `for` and `while` have the value `()`
- [R0255](R0255.md) A `loop` has the type of its `break` values

### Expressions / `break`, `continue` and labels

- [R0256](R0256.md) `break` leaves the innermost loop
- [R0257](R0257.md) `break` and `continue` stand in a loop
- [R0258](R0258.md) A label stands before a loop
- [R0259](R0259.md) `break name` and `continue name` mean the loop with this label
- [R0260](R0260.md) A loop can't have the label of a loop around it
- [R0261](R0261.md) A label isn't visible inside a function in the loop
- [R0262](R0262.md) `break value` gives a value to a `loop`
- [R0263](R0263.md) How a value after a label begins
- [R0264](R0264.md) A label is used

### Expressions / `return`

- [R0265](R0265.md) `return` ends the function with a value
- [R0266](R0266.md) `return` stands in the body of a function

### Expressions / Arrays of one value

- [R0267](R0267.md) `[value; count]` repeats a value
- [R0268](R0268.md) The count is a length
- [R0269](R0269.md) `[none; count]` works for every type

### Expressions / Indexing

- [R0270](R0270.md) An index outside a collection panics
- [R0271](R0271.md) The compiler leaves out checks that can't fail
- [R0272](R0272.md) There is no index without a check
- [R0273](R0273.md) `xs[a..b]` is a new list
- [R0274](R0274.md) `s[a..b]` is a part of the text
- [R0275](R0275.md) A range outside the length panics
- [R0276](R0276.md) Between the brackets, a range can leave out an end
- [R0277](R0277.md) Nothing changes through a part of a list

## Memory

Who owns a value, when it is copied or moved, and who may use it meanwhile. The [reference](../reference/README.md#memory) explains these rules with examples. What happens at the end of a value is in [the life of a value](#life-of-a-value).

Three words are used in many rules:

- A type is *plain* when [R0304](R0304.md) lists it.
- A value is *copied implicitly* when its type is plain or one of those in [R0315](R0315.md) and [R0316](R0316.md).
- A use *needs ownership* when it is one of those in [R0320](R0320.md).

### Memory / Values

- [R0301](R0301.md) Every variable owns its value
- [R0302](R0302.md) A value has no address
- [R0303](R0303.md) A function returns an owned value

### Memory / Copies

- [R0304](R0304.md) The plain types
- [R0305](R0305.md) A plain type has only plain fields
- [R0306](R0306.md) A plain type keeps no capability
- [R0307](R0307.md) A generic type is plain when its fields are
- [R0308](R0308.md) `Plain` can't be implemented by hand
- [R0309](R0309.md) A plain value is copied wherever it is used
- [R0310](R0310.md) What is copied implicitly is copied before a call changes its origin
- [R0311](R0311.md) A plain type implements `Copy`
- [R0312](R0312.md) A plain type has at most 64 bytes
- [R0313](R0313.md) Other values are copied only by `.copy()`
- [R0314](R0314.md) A unique resource can't be copied
- [R0315](R0315.md) Texts and shared values are copied implicitly
- [R0316](R0316.md) An `Option` or a tuple is copied implicitly like its parts
- [R0317](R0317.md) An implicit copy shares what is on the heap
- [R0318](R0318.md) A shared text is copied when an owner changes it
- [R0319](R0319.md) No other type is copied implicitly

### Memory / Moves

- [R0320](R0320.md) The last use of a variable moves its value
- [R0321](R0321.md) A borrow that lasts counts as a use until it ends
- [R0322](R0322.md) An earlier use can't take a value that can be copied
- [R0323](R0323.md) A value that can't be copied is moved by its first owner
- [R0324](R0324.md) In a loop, the next pass comes later
- [R0325](R0325.md) A value moved in one branch is moved after it
- [R0326](R0326.md) Only an owner can give a value away
- [R0327](R0327.md) A `mut` parameter can be moved out when it gets a new value
- [R0328](R0328.md) The new value comes before anything that can panic
- [R0329](R0329.md) A field can be moved on its own
- [R0330](R0330.md) A value with a moved field isn't usable as a whole
- [R0331](R0331.md) A field can't be moved out of a type with `Drop`
- [R0332](R0332.md) A pattern borrows the value it looks at
- [R0333](R0333.md) A pattern moves the parts that are needed
- [R0334](R0334.md) The parts that a pattern doesn't move are destroyed later
- [R0335](R0335.md) A guard only borrows the variables of its pattern

### Memory / Parameters

- [R0336](R0336.md) A parameter borrows by default
- [R0337](R0337.md) A `mut` parameter changes the caller's variable
- [R0338](R0338.md) An `own` parameter takes the value
- [R0339](R0339.md) The argument of a `mut` parameter is a place that can change
- [R0340](R0340.md) `&` stands before the argument of a `mut` parameter, and only there
- [R0341](R0341.md) A `mut` argument is never converted
- [R0342](R0342.md) An `own` parameter is a variable of the function
- [R0343](R0343.md) `&` has no other meaning
- [R0344](R0344.md) A receiver has the convention of `self`
- [R0345](R0345.md) A `mut self` method needs a receiver that can change
- [R0346](R0346.md) A default argument is borrowed also when it is converted

### Memory / Borrows

- [R0347](R0347.md) What borrows a value
- [R0348](R0348.md) A borrow ends with the code that made it
- [R0349](R0349.md) A borrow can't be stored
- [R0379](R0379.md) A call that borrows a value can't also take it

### Memory / Projections

- [R0350](R0350.md) A field or an element is a borrow of a part
- [R0351](R0351.md) A projection is used like a borrow
- [R0352](R0352.md) The entry of a map is borrowed where it is only looked at
- [R0353](R0353.md) The entry of a map can be changed in place
- [R0354](R0354.md) A map is borrowed as long as its entry is used
- [R0355](R0355.md) Everywhere else the entry of a map is a copy
- [R0356](R0356.md) A name for the whole entry gets a copy
- [R0357](R0357.md) A `subscript` defines a projection
- [R0358](R0358.md) A `subscript` has a parameter besides `self`
- [R0359](R0359.md) The number of values chooses the `subscript`
- [R0360](R0360.md) A `subscript` lends a part of a parameter
- [R0361](R0361.md) A name of a pattern stands for the part that it names
- [R0362](R0362.md) What a `subscript` lends can change when its base can
- [R0363](R0363.md) A `subscript` lends no right that it doesn't have
- [R0364](R0364.md) A `subscript` yields exactly once
- [R0365](R0365.md) What a `subscript` borrows exists until the access ends
- [R0366](R0366.md) An access that only gives copies ends early
- [R0367](R0367.md) The code after `yield` runs when the access ends
- [R0368](R0368.md) `return` in a `subscript` gives no value
- [R0369](R0369.md) `yield` stands in the `subscript` itself

### Memory / Exclusivity

- [R0370](R0370.md) What is borrowed to change has no other access
- [R0371](R0371.md) What is borrowed to read doesn't change
- [R0372](R0372.md) A call can't get the same variable twice to change it
- [R0373](R0373.md) Different fields are different values
- [R0374](R0374.md) Two elements of a collection count as the same value
- [R0375](R0375.md) Exclusivity is checked within one function

### Memory / Initialisation

- [R0376](R0376.md) A variable has a value before every use
- [R0377](R0377.md) A declaration without a value is assigned once
- [R0378](R0378.md) No type has an implicit zero value

## Functions

How functions are declared and called, and what a closure does with the variables around it. The [reference](../reference/README.md#functions) explains these rules with examples. How a parameter borrows or takes its argument is in [owning and borrowing](#memory--parameters).

### Functions / Declarations

- [R0401](R0401.md) A function writes its types
- [R0402](R0402.md) The clauses of a function have an order
- [R0403](R0403.md) A body is a block or one expression
- [R0404](R0404.md) A function without a body is declared elsewhere
- [R0405](R0405.md) A name means one function
- [R0406](R0406.md) Functions can be declared inside functions
- [R0464](R0464.md) No other declaration can be inside a function
- [R0407](R0407.md) A nested function doesn't see the variables around it

### Functions / Recursion

- [R0408](R0408.md) A function can call itself
- [R0409](R0409.md) With `@tailrec`, a call to itself is a jump
- [R0410](R0410.md) A `@tailrec` call is the last thing that happens
- [R0411](R0411.md) The variables are destroyed before the jump
- [R0412](R0412.md) The arguments of a `@tailrec` call outlive the jump
- [R0413](R0413.md) Where `@tailrec` stands

### Functions / Arguments

- [R0414](R0414.md) Arguments without a name come first
- [R0415](R0415.md) A variable can stand for the parameter with its name
- [R0416](R0416.md) Every parameter gets one argument
- [R0417](R0417.md) A parameter with a default can be left out
- [R0418](R0418.md) A default is computed at each call
- [R0419](R0419.md) The defaults of a trait's method stand in the trait
- [R0420](R0420.md) A number or a `Bool` in a long call has a name
- [R0421](R0421.md) What can be called

### Functions / `comptime` parameters

- [R0422](R0422.md) A `comptime` parameter takes a value known during compilation
- [R0423](R0423.md) The types of `comptime` parameters
- [R0424](R0424.md) A `comptime` parameter has no convention
- [R0425](R0425.md) A `comptime` parameter is a constant in the function
- [R0426](R0426.md) Each combination of `comptime` arguments has its own copy
- [R0427](R0427.md) `comptime assert` is checked for each copy

### Functions / Closures

- [R0428](R0428.md) The forms of a closure
- [R0429](R0429.md) The full form writes what the closure gives
- [R0430](R0430.md) The short form infers its types
- [R0431](R0431.md) The parameters of a closure have conventions
- [R0432](R0432.md) A closure can leave out `own`
- [R0433](R0433.md) A closure without `mut` only reads
- [R0434](R0434.md) The parameter of a closure can be a pattern
- [R0435](R0435.md) A closure uses the capabilities around it
- [R0436](R0436.md) `fn(` and `fn[` start a closure

### Functions / Captures

- [R0437](R0437.md) Which closures escape
- [R0438](R0438.md) A closure that doesn't escape borrows
- [R0439](R0439.md) A closure that doesn't escape can change variables
- [R0440](R0440.md) An escaping closure takes its values
- [R0441](R0441.md) An escaping closure can't change variables around it
- [R0442](R0442.md) A capture list says what a closure takes
- [R0443](R0443.md) A capture list has each name once
- [R0444](R0444.md) A closure is `Send` when its captures are
- [R0445](R0445.md) Only a `Send` closure is kept
- [R0446](R0446.md) A closure is never `Copy`

### Functions / Closures in a chain

- [R0447](R0447.md) What a chain is
- [R0448](R0448.md) When a chain is used up in place
- [R0449](R0449.md) A chain can contain others
- [R0450](R0450.md) A closure in such a chain borrows
- [R0451](R0451.md) The borrows last until the chain is used up
- [R0452](R0452.md) A closure in a chain can't change variables around it
- [R0453](R0453.md) In any other chain, the closures escape
- [R0454](R0454.md) A closure in a chain needs no `Send`
- [R0455](R0455.md) After `par()`, closures need `Send`
- [R0456](R0456.md) An iterator can't replace the methods of `Iterator`

### Functions / Function types

- [R0457](R0457.md) How a function type is written
- [R0465](R0465.md) Behind a function type as a result, `with` belongs to the function
- [R0458](R0458.md) When a function fits a function type
- [R0459](R0459.md) The errors of a function fit the type
- [R0460](R0460.md) The conventions of a declared function
- [R0461](R0461.md) When conventions match
- [R0462](R0462.md) A function type can be generic over its errors
- [R0463](R0463.md) A function value has no names and no defaults

## Types

The types that a program declares, what they contain, and how methods belong to them. The [reference](../reference/README.md#types) explains these rules with examples. What a type can do through traits is in [traits](#traits), and type parameters are in [generics](#generics).

### Types / Structs

- [R0501](R0501.md) A struct has named fields
- [R0502](R0502.md) A field can have a default value
- [R0503](R0503.md) The fields of a struct have different names
- [R0504](R0504.md) The fields of a struct are as visible as the struct
- [R0505](R0505.md) A struct literal gives every field once
- [R0506](R0506.md) A variable can stand for the field with its name
- [R0507](R0507.md) A literal can take the other fields from a value
- [R0508](R0508.md) Who can make a value of a struct
- [R0509](R0509.md) A tuple struct has positional fields
- [R0510](R0510.md) A positional field has no visibility of its own
- [R0511](R0511.md) A struct can have no fields
- [R0512](R0512.md) A struct is a type of its own
- [R0513](R0513.md) `@open` makes all fields as visible as the struct
- [R0514](R0514.md) Where `@open` stands
- [R0515](R0515.md) Only fields that exist can be named
- [R3149](R3149.md) `readonly`: other packages only read the fields
- [R3150](R3150.md) `opaque`: other packages don't see the fields

### Types / Variants

- [R0516](R0516.md) A variant has cases
- [R0517](R0517.md) How a case is written
- [R0518](R0518.md) Only cases that exist can be named
- [R0519](R0519.md) Cases have different names
- [R0520](R0520.md) `@repr(Int)` stores each case as a number
- [R0521](R0521.md) The number of a case
- [R0522](R0522.md) Cases have different numbers
- [R0523](R0523.md) Only `@repr(Int)` allows numbers
- [R0524](R0524.md) A number can become a case again
- [R0525](R0525.md) A type can't contain itself

### Types / Type aliases

- [R0526](R0526.md) An alias is another name for a type
- [R0527](R0527.md) An alias can't refer to itself

### Types / Methods

- [R0528](R0528.md) Methods stand in `impl` blocks
- [R0529](R0529.md) The blocks of a type are in its module
- [R0530](R0530.md) `self` is the first parameter of a method
- [R0531](R0531.md) A function without `self` is called on the type
- [R0532](R0532.md) A method needs a value
- [R0533](R0533.md) The name of a struct without fields calls both
- [R0534](R0534.md) An `impl` block can declare constants
- [R0535](R0535.md) `Self` is the type of the block
- [R0536](R0536.md) What the blocks of a type declare has different names
- [R0537](R0537.md) Blocks for other type arguments are separate
- [R0538](R0538.md) A case's name isn't used again
- [R0539](R0539.md) A method can have the name of a field or a case

### Types / Layout

- [R0540](R0540.md) The compiler chooses the layout
- [R0541](R0541.md) `@repr(C)` and `@repr(packed)` fix the layout of a struct
- [R0542](R0542.md) The types with a fixed layout
- [R0543](R0543.md) `@repr(C)` lays out the fields like C
- [R0544](R0544.md) `@repr(packed)` leaves no space between fields
- [R0545](R0545.md) A packed field is used like every other
- [R0546](R0546.md) The fields of a fixed layout have fixed layouts
- [R0547](R0547.md) A struct with a fixed layout has no type parameters
- [R0548](R0548.md) A variant has no fixed layout
- [R0549](R0549.md) The size of a struct can't depend on itself
- [R0550](R0550.md) The space between fields has no defined value
- [R0551](R0551.md) Bytes can be viewed as values of a type

## Traits

What a trait declares, how a type implements it, which method a call runs, and traits as types. The [reference](../reference/README.md#traits) explains these rules with examples. Bounds and type parameters are in [generics](#generics), and the traits of the language in [built-in types](#built-in-types).

### Traits / Declaring a trait

- [R0601](R0601.md) What a trait declares
- [R0602](R0602.md) A method of a trait can have a body
- [R0603](R0603.md) What a trait declares has different names
- [R0604](R0604.md) A trait can require other traits
- [R0605](R0605.md) An associated type can have bounds
- [R0606](R0606.md) A constant of a trait has a type, and may have a value
- [R0607](R0607.md) Contracts of a trait hold for every implementation

### Traits / Implementing a trait

- [R0608](R0608.md) A type implements a trait only when it says so
- [R0609](R0609.md) An `impl` gives everything that has no default
- [R0610](R0610.md) An `impl` gives nothing else
- [R0611](R0611.md) A method has the signature of the trait
- [R0612](R0612.md) The names of parameters may differ
- [R0613](R0613.md) A constant has the type of the trait
- [R0614](R0614.md) `Self` and `Self.Item` stand for what the `impl` gives
- [R0615](R0615.md) An associated type can't be made from itself
- [R0616](R0616.md) An `impl` can promise more, but not ask for more

### Traits / Constants

- [R0617](R0617.md) A constant is read through a type
- [R0618](R0618.md) A type's own constant hides the one of a trait
- [R0619](R0619.md) Two traits with the same constant are ambiguous

### Traits / Coherence

- [R0620](R0620.md) A type implements a trait at most once
- [R0621](R0621.md) A trait with other type arguments is another trait
- [R0622](R0622.md) The bounds of an implementation count
- [R0623](R0623.md) An implementation is with the trait or the type
- [R0624](R0624.md) An `impl` isn't for an associated type

### Traits / Reserved method names

- [R0625](R0625.md) Only `Copy` has a method `copy`
- [R0626](R0626.md) Only `Drop` has a method `drop`
- [R0627](R0627.md) Other things can be called `copy` and `drop`

### Traits / Which method a call runs

- [R0628](R0628.md) The order of the search
- [R0629](R0629.md) A method of the type comes first
- [R0630](R0630.md) An array has the reading methods of a list
- [R0631](R0631.md) A method of a trait needs the trait in scope
- [R0632](R0632.md) An imported module brings its traits for their methods
- [R0633](R0633.md) Two traits with the same method are ambiguous
- [R0634](R0634.md) `Trait.name(x)` calls the method of one trait
- [R0635](R0635.md) Several implementations of one trait are chosen by types
- [R0636](R0636.md) A method that isn't found is an error
- [R0637](R0637.md) An import never changes which method runs

### Traits / Traits as types

- [R0638](R0638.md) The name of a trait is a type
- [R0639](R0639.md) `A + B` is the type of what implements both
- [R0640](R0640.md) A trait type doesn't depend on its values
- [R0641](R0641.md) A value becomes a trait type where one is expected
- [R0642](R0642.md) A trait type becomes a smaller one
- [R0643](R0643.md) No other value converts by itself
- [R0644](R0644.md) What contains a value doesn't convert
- [R0645](R0645.md) Every trait can be a type
- [R0646](R0646.md) A method that returns `Self` gives the trait type
- [R0647](R0647.md) `Self` inside another type can't be returned
- [R0648](R0648.md) `.copy()` on a trait type needs a trait that requires `Copy`
- [R0649](R0649.md) A trait type can say what an associated type is
- [R0650](R0650.md) The trait itself declares this associated type
- [R0651](R0651.md) An associated type that isn't given is unknown
- [R0652](R0652.md) When a trait type meets its own bound
- [R0653](R0653.md) A trait type has no `Eq`, `Ord` or `Hash`
- [R0654](R0654.md) Generic code runs the default where it must
- [R0655](R0655.md) The constant of a trait type is the one of the trait
- [R0656](R0656.md) A trait type has no `impl` block
- [R0657](R0657.md) An `impl` for all types of a trait covers the trait type

## Errors

What a missing value is, how a function fails, and what its caller does about it. The [reference](../reference/README.md#errors) explains these rules with examples.

### Errors / Optional values

- [R0701](R0701.md) An `Option` has a value or none
- [R0702](R0702.md) A value becomes an `Option` where one is expected
- [R0703](R0703.md) `a ?? b` gives a value for `none`
- [R0704](R0704.md) `a?.f` reads through an `Option`
- [R0705](R0705.md) `?.` never nests an `Option`
- [R0706](R0706.md) `try` on an `Option` returns `none`

### Errors / Failing functions

- [R0707](R0707.md) A function lists its errors in `fails`
- [R0708](R0708.md) The return type describes success only
- [R0709](R0709.md) `fail e` ends the function with an error
- [R0710](R0710.md) An error is in the error set, or converts to one type of it
- [R0711](R0711.md) The error set decides the open type arguments of an error
- [R0712](R0712.md) `fail .Case` finds the variant in the error set
- [R0713](R0713.md) A function without `fails` can't fail
- [R0714](R0714.md) A new type in `fails` of an `export` function breaks its users

### Errors / Calling a failing function

- [R0715](R0715.md) A call that can fail is marked
- [R0716](R0716.md) `try` passes the error on
- [R0717](R0717.md) An assertion about a result takes a failing call
- [R0718](R0718.md) A closure passes no error to the function around it
- [R0719](R0719.md) A function that takes a failing function passes its errors on
- [R0720](R0720.md) The argument decides whether such a call can fail

### Errors / `catch`

- [R0721](R0721.md) `e catch default` gives a value for an error
- [R0722](R0722.md) `e catch name { … }` names the error
- [R0723](R0723.md) `e catch { … }` matches the error
- [R0724](R0724.md) What an arm of `catch` can name
- [R0725](R0725.md) `Error` hides which error it holds
- [R0726](R0726.md) The arms of `catch` cover every error
- [R0727](R0727.md) An arm of `catch` that can never run is an error
- [R0728](R0728.md) No guard on a name for errors of several types
- [R0729](R0729.md) An arm of `catch` can fail again
- [R0763](R0763.md) If there is never a value, the handler says the type
- [R0730](R0730.md) `e catch {}` ignores every error
- [R0731](R0731.md) A `catch` that nothing needs is reported

### Errors / `Result`

- [R0732](R0732.md) A `Result` stores a success or a failure
- [R0733](R0733.md) `Result.of(f)` calls `f` and stores what happened
- [R0734](R0734.md) `r.get()` is a failing call again
- [R0735](R0735.md) A `Result` can have several types of errors
- [R0736](R0736.md) An error set has the traits that all its types have
- [R0737](R0737.md) An error set can be compared when its types can

### Errors / Error types

- [R0738](R0738.md) A type in `fails` implements `Error`
- [R0739](R0739.md) `fail` and `try` give only errors
- [R0740](R0740.md) What an error can say
- [R0741](R0741.md) `@derive(Error)` writes `Error` and `Show` from attributes
- [R0742](R0742.md) `@derive(Error)` doesn't write `Debug`
- [R0743](R0743.md) `msg` shows only fields
- [R0744](R0744.md) A field in `msg` can be shown
- [R0745](R0745.md) `code` is a text without values
- [R0746](R0746.md) The field of `source` is an error itself
- [R0747](R0747.md) The attributes of an error stand on the struct or the case
- [R0748](R0748.md) The attributes of an error are checked
- [R0749](R0749.md) `fails Error` accepts every error
- [R0750](R0750.md) `context` says what the program was doing
- [R0751](R0751.md) `context` needs `Error` as the only error
- [R0752](R0752.md) `context` isn't for an `Option`
- [R0753](R0753.md) A library names its errors

### Errors / Errors as HTTP responses

- [R0754](R0754.md) `@derive(Problem)` makes a response of an error
- [R0755](R0755.md) What a problem contains
- [R0756](R0756.md) A problem leaves out what is private
- [R0757](R0757.md) A problem of the server says nothing about it

### Errors / Panics

- [R0758](R0758.md) A panic leaves every function of its task
- [R0759](R0759.md) What panics
- [R0760](R0760.md) A panic in a task leaves its `scope`
- [R0761](R0761.md) `isolate` stops a panic
- [R0762](R0762.md) A panic in `main` ends the process

## Tasks

How parts of a program run at the same time, what they share, and how they end. The [reference](../reference/README.md#tasks) explains these rules with examples. The functions and types are in [std/task](../std/task.md) and [std/sync](../std/sync.md).

### Tasks / Tasks and scopes

- [R0901](R0901.md) `spawn` starts a task
- [R0902](R0902.md) The whole expression runs in the task
- [R0903](R0903.md) A task is started in a `scope`
- [R0904](R0904.md) `scope as s` names the `Spawner` of the scope
- [R0905](R0905.md) A `Spawner` can't be kept
- [R0906](R0906.md) A scope ends after its tasks
- [R0907](R0907.md) The value of a scope is that of its block
- [R0908](R0908.md) `join` waits for a task
- [R0909](R0909.md) A `Task` can't leave its scope
- [R0910](R0910.md) A task need not be joined
- [R0911](R0911.md) The body of a task is like that of a closure
- [R0912](R0912.md) The block of a scope belongs to the function
- [R0913](R0913.md) The body of a task or a closure isn't in the scope
- [R0914](R0914.md) An error in the block of a scope cancels its tasks
- [R0915](R0915.md) Leaving a scope early waits for its tasks
- [R0916](R0916.md) A program in which every task waits for another ends

### Tasks / What a task uses

- [R0917](R0917.md) A task takes a variable as it needs it
- [R0918](R0918.md) A task borrows no variable of its scope
- [R0919](R0919.md) A task can borrow a part of something outside the scope
- [R0920](R0920.md) A task of a `Spawner` borrows nothing of its function
- [R0921](R0921.md) A task can't change its copy of a variable
- [R0922](R0922.md) Only the tasks of a scope use its `Task` and `Spawner`
- [R0923](R0923.md) What one task changes, no other task uses
- [R0924](R0924.md) What a task borrows, the scope doesn't change
- [R0925](R0925.md) Tasks can change different items of a list

### Tasks / `Send`

- [R0926](R0926.md) Only a `Send` value goes from one task to another
- [R0927](R0927.md) Most types are `Send`
- [R0928](R0928.md) The compiler decides which types are `Send`
- [R0929](R0929.md) A type parameter is `Send` only with a bound
- [R0930](R0930.md) A function type is `Send`
- [R0931](R0931.md) A closure that isn't `Send` can't be kept
- [R0932](R0932.md) A task can use a function parameter only with `own`
- [R0933](R0933.md) A trait type is `Send` when the trait requires it
- [R0934](R0934.md) An `Error` is always `Send`

### Tasks / Errors in tasks

- [R0935](R0935.md) When a task is surely joined
- [R0936](R0936.md) The errors of a task that is surely joined go to its `join`
- [R0937](R0937.md) The errors of the other tasks go to the scope
- [R0938](R0938.md) A failed task cancels the rest of its scope
- [R0939](R0939.md) A failed task cleans up first
- [R0940](R0940.md) The scope passes on the first failure
- [R0941](R0941.md) A task of a `Spawner` deals with its errors itself

### Tasks / Cancelling

- [R0942](R0942.md) `t.cancel()` cancels a task
- [R0943](R0943.md) A cancelled task stops where it waits
- [R0944](R0944.md) A cancelled task cleans up
- [R0945](R0945.md) A cleanup is never cut off
- [R0946](R0946.md) Giving back a lock always works
- [R0947](R0947.md) Nothing stops a cancellation
- [R0948](R0948.md) A cancellation loses no data
- [R0949](R0949.md) `catch` doesn't stop a panic

### Tasks / Time limits and races

- [R0950](R0950.md) `timeout(d) { … }` is a scope with a time limit
- [R0951](R0951.md) The block of a `timeout` is a body of its own
- [R0952](R0952.md) `timeout` requires `Clock`
- [R0953](R0953.md) A time limit inside another isn't later
- [R0954](R0954.md) `race { … }` gives the first success
- [R0955](R0955.md) A `race` contains only `spawn`
- [R0956](R0956.md) The tasks of a `race` have the same type

### Tasks / Channels

- [R0957](R0957.md) `channel<T>(capacity: n)` gives both ends of a channel
- [R0958](R0958.md) `send` waits while the channel is full
- [R0959](R0959.md) `send` fails without a receiver
- [R0960](R0960.md) `recv` gives `none` at the end
- [R0961](R0961.md) When a channel closes
- [R0962](R0962.md) A `Sender` can be copied, a `Receiver` can't
- [R0963](R0963.md) `select` runs the first arm that is ready
- [R0964](R0964.md) What an arm of `select` waits for
- [R0965](R0965.md) A `send` in `select` deals with its error
- [R0966](R0966.md) `after` requires `Clock`
- [R0967](R0967.md) `select` evaluates each part once
- [R0977](R0977.md) The pattern in an arm of `select` always matches
- [R0978](R0978.md) The arms of a `select` have one type

### Tasks / Parallel loops

- [R0968](R0968.md) `parallel for` runs its iterations as tasks
- [R0969](R0969.md) An iteration is like the body of a task
- [R0970](R0970.md) What a parallel loop uses is `Send`
- [R0971](R0971.md) An iteration changes only its own item
- [R0972](R0972.md) A loop that changes `out[i]` uses `out` for nothing else
- [R0973](R0973.md) `chunk` and `workers` don't change the result

### Tasks / Shared values

- [R0974](R0974.md) Tasks share a value through a `SyncSharedPtr`
- [R0975](R0975.md) A shared value is changed through a lock or an `Atomic`
- [R0976](R0976.md) A lock is held for one call

## Capabilities

What code may do outside the program, and who allows it. The [reference](../reference/README.md#capabilities) explains these rules with examples.

### Capabilities / Declaring

- [R1001](R1001.md) A capability is a trait with `capability` before it
- [R1002](R1002.md) The name of a capability stands for its implementation
- [R1003](R1003.md) Only a capability can be required or provided
- [R1004](R1004.md) `Std` stands for every standard capability
- [R1005](R1005.md) `Gpu`, `Log` and `Metrics` aren't finished
- [R1049](R1049.md) Tasks can share what a capability stands for

### Capabilities / Requiring

- [R1006](R1006.md) A function names the capabilities that it requires
- [R1007](R1007.md) A function without `with` requires nothing
- [R1008](R1008.md) `fs`, `net`, `env`, `rand` and `log` use their capability

### Capabilities / Providing

- [R1009](R1009.md) `using` provides an implementation for a block
- [R1010](R1010.md) What `using` provides implements the capability
- [R1011](R1011.md) `Std` can't be provided
- [R1012](R1012.md) The innermost `using` counts
- [R1013](R1013.md) The new implementation can use the old one
- [R1014](R1014.md) `using` with a variable uses the variable itself
- [R1015](R1015.md) What keeps an implementation keeps its value alive
- [R1016](R1016.md) A variable that is kept can't be moved out
- [R1017](R1017.md) A value with nothing to clean up is copied for the block
- [R1018](R1018.md) A borrowed implementation can't be kept
- [R1019](R1019.md) With other tasks, this panic ends the program

### Capabilities / Implementations with capabilities

- [R1020](R1020.md) An `impl` can name the capabilities of its methods
- [R1021](R1021.md) A function without `self` can't use them
- [R1022](R1022.md) Making such a value requires the capabilities
- [R1023](R1023.md) The value uses the implementations from where it was made
- [R1024](R1024.md) The value keeps the implementations alive
- [R1025](R1025.md) A copy keeps the same implementations
- [R1026](R1026.md) Only the `impl` of a trait for a type of the module has `with`
- [R1027](R1027.md) A method requires no more than its trait says
- [R1028](R1028.md) A capability in the method comes from the caller
- [R1029](R1029.md) A value that keeps an implementation can be taken apart

### Capabilities / Where capabilities come from

- [R1030](R1030.md) `main` starts with the implementations of the system
- [R1031](R1031.md) A test holds no capability
- [R1032](R1032.md) Only an `@integration` test names capabilities
- [R1033](R1033.md) An `@integration` test holds the real implementations
- [R1034](R1034.md) A closure keeps the implementations that it needs
- [R1035](R1035.md) A function as a value works like a closure
- [R1036](R1036.md) A task holds the capabilities of its `spawn`
- [R1037](R1037.md) An example in the documentation holds capabilities

### Capabilities / The rights of a program

- [R1038](R1038.md) The `with` of `main` limits the program
- [R1039](R1039.md) Using `main` requires its capabilities
- [R1040](R1040.md) The implementations of the system are named only where the capability is real
- [R1041](R1041.md) Code for tests can name `SystemClock`
- [R1042](R1042.md) A target can lack capabilities
- [R1043](R1043.md) What `main` does without a capability
- [R1044](R1044.md) System code and C aren't checked
- [R1048](R1048.md) A program that is started isn't limited
- [R1045](R1045.md) Capabilities are checked only during compilation
- [R1046](R1046.md) A function without `with` receives nothing
- [R1047](R1047.md) A capability with one implementation costs no indirect call

## Modules

How a program is divided into files, modules and packages, and what each can see of the others. The [reference](../reference/README.md#modules) explains these rules with examples.

### Modules / Modules

- [R1201](R1201.md) A module is a directory
- [R1202](R1202.md) The order of declarations doesn't matter
- [R1203](R1203.md) A name is declared once in a module
- [R1204](R1204.md) Derives have names of their own

### Modules / Imports

- [R1205](R1205.md) An import is at the top of a file and holds for it alone
- [R1206](R1206.md) How the path of an import starts
- [R1207](R1207.md) The imported module exists
- [R1208](R1208.md) `import a/b;` binds `b`
- [R1209](R1209.md) `as` gives another name
- [R1210](R1210.md) A module whose name isn't an identifier needs `as`
- [R1211](R1211.md) `import a/b.{C, d};` binds items
- [R1212](R1212.md) An imported item exists
- [R1213](R1213.md) A package imports its own modules with `~`
- [R1214](R1214.md) How messages name a module
- [R1215](R1215.md) No import is relative, and none takes everything
- [R1216](R1216.md) An import that the file doesn't use is an error
- [R1217](R1217.md) Modules don't import each other in a circle
- [R1218](R1218.md) The imports of `*_test.tsr` files don't count for a circle
- [R1219](R1219.md) A module of the prelude can be imported
- [R1220](R1220.md) An import can hide a name of the prelude
- [R1221](R1221.md) A name is bound once in a file

### Modules / Visibility

- [R1222](R1222.md) Who can see an item
- [R1223](R1223.md) The members of an `impl` are as visible as the type
- [R1224](R1224.md) The members of a trait are as visible as the trait
- [R1249](R1249.md) A declaration in a function has no visibility
- [R1225](R1225.md) An implementation is visible where its trait and its type are
- [R1226](R1226.md) A `helper` hides nothing outside its package
- [R1227](R1227.md) A signature uses only types that its users can see
- [R1228](R1228.md) `@internal` leaves an `export` item out of the documentation
- [R1229](R1229.md) The files in `tests/` see only what is `export`
- [R1230](R1230.md) A directory in `tests/` is a module for tests
- [R1231](R1231.md) A directory in `tests/` with a `tsootr.toml` is a package of its own
- [R3151](R3151.md) `helper` keeps a member inside the package
- [R3152](R3152.md) Where `readonly`, `opaque` and `helper` stand

### Modules / Packages

- [R1232](R1232.md) A package is a directory with `tsootr.toml`
- [R1233](R1233.md) The name of a package is a path
- [R1234](R1234.md) A build takes the lowest version that is enough
- [R1235](R1235.md) Two major versions are two packages
- [R1236](R1236.md) Installing a package runs none of its code
- [R1237](R1237.md) The packages of a workspace share a lock file and a cache
- [R1250](R1250.md) Each member of a workspace has a package
- [R1238](R1238.md) `path` names the directory of a dependency
- [R1239](R1239.md) A dependency without `path` can't be used yet
- [R1240](R1240.md) Packages don't depend on each other in a circle
- [R1241](R1241.md) A build has one package of each name
- [R1242](R1242.md) A program contains what its dependencies need
- [R1243](R1243.md) Lints of a dependency aren't reported
- [R1244](R1244.md) Only tests use `[dev-dependencies]`
- [R1245](R1245.md) The users of a package don't need its `[dev-dependencies]`

### Modules / Editions

- [R1246](R1246.md) The `edition` of a package fixes its syntax
- [R1247](R1247.md) A compiler knows every edition
- [R1248](R1248.md) The prelude grows only with an edition

## Compile time

What runs while a program is compiled: `comptime`, reflection, derives, attributes and template literals. The [reference](../reference/README.md#compile-time) explains these rules with examples.

### Compile time / `comptime`

- [R1301](R1301.md) `comptime e` is evaluated during compilation
- [R1302](R1302.md) What compile-time code can name
- [R1303](R1303.md) Any function without capabilities can run during compilation
- [R1304](R1304.md) `comptime.embed_file` puts a file into the program
- [R1305](R1305.md) Compile-time code has a budget of steps
- [R1306](R1306.md) `comptime assert` is checked during compilation
- [R1307](R1307.md) `if comptime` compiles one branch
- [R1308](R1308.md) Both branches of `if comptime` are checked
- [R1309](R1309.md) A panic during compilation is an error
- [R1310](R1310.md) A constant can't change
- [R1311](R1311.md) What a constant can't contain
- [R1312](R1312.md) A constant isn't too deep
- [R1313](R1313.md) A `comptime fn` runs only during compilation
- [R1314](R1314.md) A constant doesn't need itself
- [R1315](R1315.md) `comptime` expressions aren't too deep

### Compile time / Reflection

- [R1316](R1316.md) The name of a type is a value of `Type`
- [R1317](R1317.md) Types are values only during compilation
- [R1318](R1318.md) What a `Type` can tell
- [R1319](R1319.md) What is a primitive type
- [R1320](R1320.md) A `Type` can be compared and shown
- [R1321](R1321.md) What a `Field` can tell
- [R1322](R1322.md) `f.default()` gives the code of a default value
- [R1323](R1323.md) What a `Case` can tell
- [R1324](R1324.md) `doc()` gives the text of the documentation

### Compile time / Derives

- [R1325](R1325.md) `derive` declares a derive
- [R1326](R1326.md) The names of derives are only in `@derive`
- [R1327](R1327.md) The derives of the standard library need no import
- [R1328](R1328.md) `@derive(A, B)` runs each derive for a type
- [R1329](R1329.md) A derive gives only `impl` blocks
- [R1330](R1330.md) The code of a derive is checked like written code
- [R1331](R1331.md) Names in the code of a derive
- [R1332](R1332.md) A derive doesn't see the code of other derives
- [R1333](R1333.md) A derive for a generic type gets its parameters
- [R1334](R1334.md) `tsootr expand` shows the code of the derives

### Compile time / Code in a `quote`

- [R1335](R1335.md) `quote { … }` is code as a value
- [R1336](R1336.md) The code in a `quote` isn't checked there
- [R1337](R1337.md) `{` without a space inserts a value
- [R1338](R1338.md) What an inserted value becomes
- [R1339](R1339.md) `ident(text)` makes a name
- [R1340](R1340.md) `quote` runs only during compilation

### Compile time / Attributes

- [R1341](R1341.md) An attribute stands before what it describes
- [R1342](R1342.md) The forms of an attribute
- [R1343](R1343.md) An attribute is written once on a declaration
- [R1344](R1344.md) The value of an attribute is a constant
- [R1345](R1345.md) An attribute that nothing reads is an error
- [R1346](R1346.md) A wrong or missing value of an attribute is an error
- [R1347](R1347.md) The attributes that the compiler reads
- [R1348](R1348.md) `@inline` and `@cold` are advice
- [R1349](R1349.md) The result of a `@must_use` function is used
- [R1350](R1350.md) A use of something deprecated is reported
- [R1351](R1351.md) `@internal` stands only on something with `export`
- [R1352](R1352.md) An attribute that isn't built yet is an error
- [R1364](R1364.md) A function for a GPU has a mark

### Compile time / Attributes of derives

- [R1353](R1353.md) A derive names its attributes in `attrs`
- [R1354](R1354.md) The attributes of a derive are for its types
- [R1355](R1355.md) How the value of an attribute is written
- [R1356](R1356.md) `attr` reads an attribute
- [R1357](R1357.md) Only the body of the derive reads its attributes

### Compile time / Template literals

- [R1358](R1358.md) A tag before a text makes a template literal
- [R1359](R1359.md) The text of a template is checked during compilation
- [R1360](R1360.md) The values of a template have the type of its format
- [R1361](R1361.md) A value with a format becomes text
- [R1362](R1362.md) `build` makes the value of the literal
- [R1363](R1363.md) A template literal isn't a `Str`

## Contracts

What has to be true when a function is called, when it returns, and for every value of a type. The [reference](../reference/README.md#contracts) explains these rules with examples.

### Contracts / Declaring a contract

- [R1701](R1701.md) A contract is a condition with a name
- [R1702](R1702.md) A contract can have several clauses
- [R1703](R1703.md) The result type of a contract isn't written
- [R1704](R1704.md) A contract can be generic and `export`
- [R1705](R1705.md) A contract can belong to a type or a trait
- [R1706](R1706.md) `else` gives a message
- [R1707](R1707.md) A contract is also a function
- [R1708](R1708.md) Such a call always runs

### Contracts / What a condition can do

These rules hold for contracts, for the clauses `requires` and `ensures`, and for `invariant`.

- [R1709](R1709.md) A condition uses no capability
- [R1710](R1710.md) A condition can't fail
- [R1711](R1711.md) A condition changes nothing
- [R1712](R1712.md) The parameters of a contract are borrowed
- [R1713](R1713.md) A contract can't give its parameters away
- [R1714](R1714.md) A contract doesn't call itself
- [R1715](R1715.md) `return` can't leave a clause
- [R1716](R1716.md) A panic in a condition breaks the contract

### Contracts / Clauses of a function

- [R1717](R1717.md) `requires` says what is true before a call
- [R1718](R1718.md) Several clauses of a kind work as one
- [R1719](R1719.md) `result` is the value that the function returned
- [R1720](R1720.md) `old(e)` is the value from the start of the function
- [R1721](R1721.md) `old(e)` uses only parameters
- [R1722](R1722.md) `old` can't be in `comptime` or in a closure with a capture list
- [R1723](R1723.md) `old` copies nothing by itself
- [R1724](R1724.md) `ensures` is checked only after a success
- [R1725](R1725.md) `ensures` can't use an `own` parameter
- [R1726](R1726.md) An `own` parameter that is copied implicitly can be used in `ensures`
- [R1727](R1727.md) The order of the checks

### Contracts / Invariants

- [R1728](R1728.md) `invariant` says what is true for every value of a struct
- [R1729](R1729.md) An invariant is checked when a value is made
- [R1730](R1730.md) An invariant is checked after each `mut self` method
- [R1731](R1731.md) An invariant isn't checked elsewhere

### Contracts / Contracts of traits

- [R1732](R1732.md) The clauses of a trait hold for every call
- [R1733](R1733.md) The clauses of the trait are around those of the implementation

### Contracts / Checking

- [R1734](R1734.md) A contract that is broken panics
- [R1735](R1735.md) `catch` doesn't see a broken contract
- [R1736](R1736.md) Who is blamed
- [R1737](R1737.md) The mode says which clauses are checked
- [R1738](R1738.md) A release build checks no contract
- [R1739](R1739.md) Leaving out the checks changes no correct program
- [R1740](R1740.md) During compilation every clause is checked
- [R1741](R1741.md) Contracts can be proved

### Contracts / The report

- [R1742](R1742.md) The first line names the clause
- [R1743](R1743.md) `clause` shows the part of a contract that failed
- [R1744](R1744.md) `message` shows the texts of `else`
- [R1745](R1745.md) `values` shows what the clause used
- [R1746](R1746.md) The last lines show the place
- [R1747](R1747.md) `panic` replaces the lines about the clause

## System layer

Code that uses addresses, exact layouts and instructions of the processor: the runtime, drivers and kernels. The [reference](../reference/README.md#system-layer) explains these rules with examples. Programs without an operating system are in [their own page](#programs-without-a-system), and calls of C in [another](#calling-c).

`std/sys` isn't frozen, and can change with every version. The marks of system code are.

### System layer / Permission

- [R1901](R1901.md) A package asks for system code
- [R1902](R1902.md) The built package allows the system code of others
- [R1903](R1903.md) `allow` names only packages with system code
- [R1904](R1904.md) No argument of a command allows system code
- [R1905](R1905.md) A single file can't contain system code
- [R1906](R1906.md) Only the standard library uses `std/runtime` and `@builtin`

### System layer / Marks

- [R1907](R1907.md) `@system { … }` allows system code
- [R1908](R1908.md) A `@system` function needs something from its caller
- [R1909](R1909.md) The body of a `@system` function is ordinary code
- [R1910](R1910.md) A `@system` method belongs to a `@system` method of the trait
- [R1911](R1911.md) `main` can't be `@system`
- [R1912](R1912.md) Each mark has a `Safety:` text
- [R1913](R1913.md) An `export` function with an address is `@system`
- [R1914](R1914.md) System code switches no check off
- [R1915](R1915.md) `tsootr audit --system` lists the marks
- [R1916](R1916.md) Code that uses `std/sys` is compiled to run

### System layer / Addresses

- [R1917](R1917.md) `sys.Ptr<T>` and `sys.PtrMut<T>` are addresses
- [R1918](R1918.md) `p.read()` and `p.write(x)` use the memory
- [R1919](R1919.md) `sys.with_ptr(x, f)` gives the address of a variable
- [R1920](R1920.md) `sys.lend_at(at, f)` lends the value at an address
- [R1921](R1921.md) `sys.allocate(size)` gives new memory
- [R1922](R1922.md) `sys.static_of<T>()` gives memory that exists once
- [R1923](R1923.md) `static_of` can ask for an alignment
- [R1924](R1924.md) Values can be seen as bytes

### System layer / Addresses and tasks

- [R1925](R1925.md) An address isn't `Send`
- [R1926](R1926.md) `@system impl Send` makes a type with addresses `Send`
- [R1927](R1927.md) The promise is only about the addresses
- [R1928](R1928.md) An `impl` of `Send` has no other bounds
- [R1929](R1929.md) The number of an address is `Send`

### System layer / What system code leaves true

Ordinary code relies on these rules. They hold when a `@system` block ends, also by a panic, and the compiler can't check them.

- [R1930](R1930.md) Every value is valid for its type
- [R1931](R1931.md) Every value has one owner and is destroyed at most once
- [R1932](R1932.md) Nothing else uses a value that is being changed
- [R1933](R1933.md) Memory is given back once, with its size
- [R1934](R1934.md) An address from `with_ptr` isn't kept
- [R1935](R1935.md) Threads share memory only through atomics or a lock
- [R1936](R1936.md) A task goes on only after its registers are saved
- [R1937](R1937.md) Code of an interrupt doesn't allocate or wait
- [R1938](R1938.md) A field that a block relies on is private

### System layer / Layout

- [R1939](R1939.md) `@repr(C, overlay)` puts all fields at the start
- [R1940](R1940.md) The fields of an overlay have a fixed layout and no `Drop`
- [R1941](R1941.md) An overlay has no `invariant`
- [R1942](R1942.md) An overlay is written with one field
- [R1943](R1943.md) Assigning to a field of an overlay changes only its bytes
- [R1944](R1944.md) The fields of an overlay are one place
- [R1945](R1945.md) Reading a field of an overlay is system code
- [R1946](R1946.md) An overlay can derive only `Plain` and `Copy`
- [R1947](R1947.md) `sys.size_of<T>()` and `sys.align_of<T>()` give bytes
- [R1948](R1948.md) `sys.offset_of<T>("field")` says where a field starts
- [R1949](R1949.md) There are no fields of single bits

### System layer / Order of accesses

- [R1950](R1950.md) `volatile_read` and `volatile_write` are one access each
- [R1951](R1951.md) What a volatile access can read
- [R1952](R1952.md) A volatile access says nothing to other threads
- [R1953](R1953.md) The atomic operations
- [R1954](R1954.md) An atomic operation has an order
- [R1955](R1955.md) `.Acquire` sees what came before a `.Release`
- [R1956](R1956.md) A load has no `.Release`, and a store no `.Acquire`
- [R1957](R1957.md) A `compare_swap` that finds another value only reads
- [R1958](R1958.md) `sys.fence(order)` orders the accesses around it
- [R1959](R1959.md) `sys.compiler_fence(order)` orders only for the compiler
- [R1960](R1960.md) `Atomic<T>` of `std/sync` is always `.Sequential`

### System layer / Checks in tests

- [R1961](R1961.md) `--sys-check` checks each access to an address
- [R1962](R1962.md) The check includes all system code of the program
- [R1963](R1963.md) What the check finds
- [R1964](R1964.md) The check knows the memory of the program
- [R1965](R1965.md) `sys.mark_free` and `sys.mark_used` divide memory for the check
- [R1966](R1966.md) A mistake that the check finds ends the program
- [R1967](R1967.md) The check doesn't find everything

### System layer / Libraries of the system

- [R1968](R1968.md) System code can load a library while the program runs

## Life of a value

When a value is destroyed, how a value can have several owners, and how a function promises not to ask for memory. The [reference](../reference/L0045.md) explains these rules with examples. The words *plain*, *copied implicitly* and *needs ownership* are those of [owning and borrowing](#memory).

### Life of a value / Destruction

- [R2001](R2001.md) A value is destroyed when its owner goes out of scope
- [R2002](R2002.md) A moved value is destroyed by its new owner
- [R2003](R2003.md) Variables are destroyed in reverse order
- [R2059](R2059.md) A pattern in a declaration counts as one variable
- [R2004](R2004.md) `defer` takes part in the order
- [R2005](R2005.md) A struct is destroyed before its fields
- [R2060](R2060.md) A case is destroyed before its fields
- [R2006](R2006.md) A list is destroyed from front to back
- [R2061](R2061.md) Sets and maps are destroyed in the order of iteration
- [R2007](R2007.md) A temporary value is destroyed after the call that uses it
- [R2008](R2008.md) What a pattern or a loop looks at stays until its code is done
- [R2009](R2009.md) A panic destroys what is in scope
- [R2010](R2010.md) A panic destroys everything exactly once
- [R2011](R2011.md) A panic in `drop` doesn't stop the destruction
- [R2012](R2012.md) A second panic ends the program
- [R2013](R2013.md) A panic that is stopped inside `drop` isn't a second one
- [R2014](R2014.md) Destroying a value never uses up the stack

### Life of a value / `drop`

- [R2015](R2015.md) Only `impl Drop for T` gives a type a `drop` method
- [R2016](R2016.md) `drop` can't fail
- [R2017](R2017.md) A `drop` that needs a capability names it on the block
- [R2018](R2018.md) `drop` runs exactly once for each value
- [R2019](R2019.md) `drop` can't be called
- [R2020](R2020.md) `discard` destroys a value early
- [R3153](R3153.md) A buffered stream is finished or flushed

### Life of a value / `defer`

- [R2021](R2021.md) `defer` runs when its scope is left
- [R2022](R2022.md) Nothing leaves a `defer`
- [R2023](R2023.md) `errdefer` runs only after an error
- [R2024](R2024.md) Deferred actions run in reverse order
- [R2025](R2025.md) A deferred action sees the variables before it

### Life of a value / Shared values

- [R2026](R2026.md) `SharedPtr` and `SyncSharedPtr` share a value
- [R2027](R2027.md) A shared value can't change
- [R2028](R2028.md) A shared value changes only through a type that guards it
- [R2058](R2058.md) `make_mut` changes the value of one owner
- [R2029](R2029.md) `SharedPtr` isn't `Send`
- [R2030](R2030.md) `SyncSharedPtr<T>` is `Send` when `T` is

### Life of a value / Reading through `SinglePtr`, `SharedPtr` and `SyncSharedPtr`

These three are called *wrappers* here.

- [R2031](R2031.md) A wrapper is read like the value inside
- [R2032](R2032.md) The value inside may also be converted
- [R2033](R2033.md) A pattern that is only a name matches the wrapper
- [R2034](R2034.md) Each part of a pattern is read through
- [R2035](R2035.md) A method of the wrapper comes first
- [R2036](R2036.md) The value in a `SinglePtr` can be changed in place
- [R2037](R2037.md) A value can't be moved out through a wrapper
- [R2038](R2038.md) An `own` parameter doesn't accept a wrapper
- [R2039](R2039.md) `into_inner` takes the value out of a `SinglePtr`
- [R2040](R2040.md) A type that isn't known yet gets the wrapper

### Life of a value / Functions that don't allocate

- [R2041](R2041.md) A function with `@no_alloc` can't ask for memory
- [R2042](R2042.md) The functions that it calls need no mark
- [R2043](R2043.md) The error shows the way to the allocation
- [R2044](R2044.md) Every request for memory counts
- [R2045](R2045.md) Giving memory back doesn't count
- [R2046](R2046.md) An implicit copy doesn't count
- [R2047](R2047.md) A panic doesn't count from the moment it begins
- [R2048](R2048.md) The text for a panic counts
- [R2049](R2049.md) A closure counts as called
- [R2050](R2050.md) A function value from elsewhere doesn't count
- [R2051](R2051.md) A method that isn't known needs the mark in its trait
- [R2052](R2052.md) The mark in a trait holds for every implementation
- [R2053](R2053.md) A C function can't be called
- [R2054](R2054.md) Where `@no_alloc` stands
- [R2055](R2055.md) Each copy of a generic function is checked by itself
- [R2056](R2056.md) Only functions that the program can reach are checked
- [R2057](R2057.md) The answer doesn't depend on an optimisation

## Numbers and operators

What a literal is, how numbers are converted and computed, and what each operator does. The [reference](../reference/README.md#numbers-and-operators) explains these rules with examples and tables. The number types and their sizes are in [built-in types](#built-in-types).

### Numbers and operators / Literals

- [R2101](R2101.md) A whole number takes its type from the context
- [R2102](R2102.md) A number with a fraction takes its type from the context
- [R2103](R2103.md) A whole number never becomes a float
- [R2104](R2104.md) Literals of `Decimal` and `BigInt`
- [R2105](R2105.md) A literal fits its type
- [R2106](R2106.md) A minus sign belongs to the literal after it
- [R2107](R2107.md) The argument of a conversion has no context
- [R2108](R2108.md) A literal becomes a type that is made from it
- [R2109](R2109.md) A literal becomes the type inside an `Option`
- [R2110](R2110.md) The items of a list or a map convert by the same rule
- [R2111](R2111.md) `From<Int>` and `From<Float>` come first
- [R2112](R2112.md) A literal needs one way to convert
- [R2113](R2113.md) Only a literal converts by itself
- [R2114](R2114.md) A literal in a pattern never converts

### Numbers and operators / Conversions

- [R2115](R2115.md) No number is converted implicitly
- [R2116](R2116.md) `T(x)` converts a number or panics
- [R2117](R2117.md) `T.try_from(x)` converts a number or gives `none`
- [R2118](R2118.md) `T(x)` and `T.try_from(x)` drop the fraction of a float
- [R2119](R2119.md) `truncate` keeps the lowest bits of an integer
- [R2120](R2120.md) `truncate` gives the nearest number for a float
- [R2121](R2121.md) Every number fits a float type
- [R2122](R2122.md) Only number types convert this way

### Numbers and operators / Arithmetic

- [R2123](R2123.md) Integer overflow panics
- [R2124](R2124.md) `+%`, `-%` and `*%` wrap around
- [R2125](R2125.md) Division of an integer by zero panics
- [R2126](R2126.md) `/` on integers rounds toward zero
- [R2127](R2127.md) The sign of `%` follows the dividend
- [R2128](R2128.md) `Int` and `Duration` aren't added
- [R2129](R2129.md) An integer times a `Duration` scales it
- [R2161](R2161.md) What can be computed with a `Duration`
- [R2130](R2130.md) `Float` follows IEEE 754
- [R2131](R2131.md) A comparison with `NaN` is false
- [R2132](R2132.md) In generic code, `NaN` comes after every number
- [R2133](R2133.md) `total_cmp` orders every float
- [R2134](R2134.md) A float can't be a key
- [R2135](R2135.md) `Decimal` has no `/`

### Numbers and operators / Precedence

- [R2136](R2136.md) The precedence of the operators
- [R2137](R2137.md) Operators without associativity don't chain
- [R2138](R2138.md) The place of a symbol decides its meaning
- [R2139](R2139.md) `&` between two operands is bitwise AND
- [R2140](R2140.md) `|` in a pattern separates alternatives
- [R2141](R2141.md) `||` ends a pattern
- [R2142](R2142.md) `>>` in type arguments closes two lists
- [R2143](R2143.md) `~` in an import names the current package

### Numbers and operators / Logical operators

- [R2144](R2144.md) `!`, `&&` and `||` work on `Bool`
- [R2145](R2145.md) There is no `&&=` and no `||=`
- [R2146](R2146.md) `and`, `or` and `not` aren't operators

### Numbers and operators / Bitwise operators

- [R2147](R2147.md) The bitwise operators work on integers
- [R2148](R2148.md) `&`, `|` and `^` need two operands of one type
- [R2149](R2149.md) A shift is by an `Int`
- [R2150](R2150.md) A shift by too many bits panics
- [R2151](R2151.md) The bits that a shift moves out are lost
- [R2152](R2152.md) What a shift fills in
- [R2153](R2153.md) Other operations on bits are methods

### Numbers and operators / Assignment

- [R2154](R2154.md) An assignment has no value
- [R2155](R2155.md) `x op= e` means `x = x op e`
- [R2156](R2156.md) There is no `++` and no `--`

### Numbers and operators / Operators for other types

- [R2157](R2157.md) A type gets an operator by implementing its trait
- [R2158](R2158.md) `!=` comes with `Eq`
- [R2159](R2159.md) The comparisons come with `Ord`
- [R2160](R2160.md) No other operator can be implemented

## Built-in types

The types and traits that the language itself knows, how their values are shown, and what a derive writes. The [reference](../reference/README.md#built-in-types) explains these rules with examples. The methods of each type are in the [standard library](../std/README.md).

### Built-in types / Types

- [R2201](R2201.md) The number types
- [R2202](R2202.md) Three types have a second name
- [R2203](R2203.md) The other simple types
- [R2204](R2204.md) There is no short form for `Option`
- [R2205](R2205.md) `Result` isn't plain
- [R2206](R2206.md) The prelude needs no import
- [R2207](R2207.md) Only the standard library declares built-in items
- [R2208](R2208.md) How a built-in item is declared

### Built-in types / Functions that never return

- [R2209](R2209.md) `panic`, `todo` and `unreachable` have the type `Never`
- [R2210](R2210.md) A release build warns about `todo`
- [R2211](R2211.md) `assert` panics when its condition is false

### Built-in types / Core traits

- [R2212](R2212.md) The traits that the language uses
- [R2213](R2213.md) Some traits require others
- [R2214](R2214.md) Equal values have equal hashes
- [R2215](R2215.md) What the simple types implement
- [R2216](R2216.md) A tuple or an array implements what its items do
- [R2217](R2217.md) `Never` implements every trait

### Built-in types / How values are shown

- [R2218](R2218.md) `"{x}"` uses `Show`, and `"{x:?}"` uses `Debug`
- [R2219](R2219.md) How the values of the prelude are shown
- [R2220](R2220.md) `Debug` escapes what a reader can't see
- [R2221](R2221.md) A secret is shown as `***`

### Built-in types / Derives

- [R2222](R2222.md) `@derive` writes an implementation
- [R2223](R2223.md) The derived `Debug` of a struct
- [R2224](R2224.md) The derived `Debug` of a variant
- [R2225](R2225.md) Values inside use their own `Debug`
- [R2226](R2226.md) `Show` is derived only for a variant without data
- [R2227](R2227.md) Every field implements the derived trait
- [R2228](R2228.md) A derived `Default` uses the default of a field
- [R2229](R2229.md) A derived `Default` of a variant
- [R2230](R2230.md) A derive doesn't bring the traits that it requires
- [R2231](R2231.md) A generic type has a derived trait when its arguments have it
- [R2232](R2232.md) A field of an associated type needs a bound

## Generics

Type parameters, what they can do, how their types are found, and lengths. The [reference](../reference/README.md#generics) explains these rules with examples.

### Generics / Type parameters

- [R2301](R2301.md) What can have type parameters
- [R2302](R2302.md) The parameters of an item have different names
- [R2303](R2303.md) A bound can stand after the signature
- [R2304](R2304.md) A bound can say what an associated type is
- [R2305](R2305.md) The trait of the bound declares this associated type
- [R2306](R2306.md) Other places can't say it

### Generics / Associated types

- [R2307](R2307.md) The bound says which associated type is meant
- [R2308](R2308.md) Two bounds with the same associated type are ambiguous
- [R2309](R2309.md) `Money.Out` needs one answer
- [R2310](R2310.md) An associated type is a type of its own

### Generics / Defaults

- [R2311](R2311.md) A type parameter of a trait can have a default
- [R2312](R2312.md) Only traits and functions have such defaults
- [R2313](R2313.md) The default of a function is used last
- [R2314](R2314.md) A default can give a closure its types
- [R2315](R2315.md) A method of an `impl` has no defaults of its own

### Generics / Type arguments

- [R2316](R2316.md) Type arguments are inferred
- [R2317](R2317.md) A written type argument decides
- [R2318](R2318.md) All type arguments are written, or none
- [R2319](R2319.md) Only functions and types take type arguments
- [R2320](R2320.md) A value of type `T` can do what its bounds say
- [R2321](R2321.md) A value of an associated type can do what its bounds say
- [R2322](R2322.md) Every type argument meets the bounds
- [R2323](R2323.md) A type is checked also where it is only written
- [R2324](R2324.md) An alias needs no bounds
- [R2325](R2325.md) Each list of type arguments has its own copy
- [R2326](R2326.md) What generics can't do

### Generics / Lengths

- [R2327](R2327.md) A length is a `comptime` type parameter
- [R2328](R2328.md) What a length is used for
- [R2329](R2329.md) A length is inferred or written
- [R2330](R2330.md) What can be written as a length
- [R2331](R2331.md) A length and a type don't stand for each other
- [R2332](R2332.md) A length isn't negative
- [R2333](R2333.md) Different lengths make different types
- [R2334](R2334.md) Lengths are equal when their values are
- [R2335](R2335.md) An expression with a parameter equals only itself
- [R2336](R2336.md) Types don't compute with a length
- [R2337](R2337.md) A relation between lengths is checked in the body

## Tests

How a package tests itself: `test`, assertions, tables, properties and snapshots. The [reference](../reference/README.md#tests) explains these rules with examples. The functions are in [std/testing](../std/testing.md).

### Tests / Declaring a test

- [R2401](R2401.md) `test "name" { … }` declares a test
- [R2402](R2402.md) A program doesn't contain its tests
- [R2403](R2403.md) `test group "name" { … }` holds tests
- [R2404](R2404.md) The functions of a group are visible only in it
- [R2405](R2405.md) The full name of a test has the names of its groups
- [R2406](R2406.md) Two tests of a module have different full names
- [R2407](R2407.md) The body of a test can fail

### Tests / When a test fails

- [R2408](R2408.md) A test passes when nothing went wrong
- [R2409](R2409.md) A failed test doesn't change the others

### Tests / Assertions

- [R2410](R2410.md) Assertions are visible only in tests
- [R2411](R2411.md) A test goes on after a failed assertion
- [R2412](R2412.md) `require`, `expect_ok` and `expect_some` stop the test
- [R2413](R2413.md) A failure shows the assertion and its values
- [R2414](R2414.md) `expect` and `require` show the parts of a condition
- [R2415](R2415.md) The second argument of `expect_err` and `expect_match` is a pattern
- [R2416](R2416.md) The pattern of `expect_err` is for the error

### Tests / Table tests

- [R2417](R2417.md) A test with a table runs for each row
- [R2418](R2418.md) Each row is a test of its own
- [R2419](R2419.md) The name of a row shows its values
- [R2420](R2420.md) `where` leaves out rows
- [R2421](R2421.md) The body borrows its row

### Tests / Property tests

- [R2422](R2422.md) A test for `any` runs with values that are made up
- [R2423](R2423.md) The type of such a variable has `Arbitrary`
- [R2424](R2424.md) A test can take its values from a `Gen`
- [R2425](R2425.md) A property test runs 100 times
- [R2426](R2426.md) The inputs begin with the simplest values
- [R2427](R2427.md) `where` leaves out inputs
- [R2428](R2428.md) An input that breaks a `requires` is left out
- [R2429](R2429.md) A property test that leaves out too much fails
- [R2430](R2430.md) A property test reports the smallest input
- [R2431](R2431.md) A property test has the same inputs in every run
- [R2432](R2432.md) `@timeout` counts for all inputs together
- [R2433](R2433.md) A property test has no snapshots

### Tests / Attributes of tests

- [R2434](R2434.md) The value of an attribute of a test is a literal
- [R2435](R2435.md) `@cases` is only for property tests
- [R2436](R2436.md) An attribute of a test is only for tests
- [R2437](R2437.md) What the attributes of tests do
- [R2438](R2438.md) `@only` isn't left in by mistake
- [R2439](R2439.md) `@timeout` counts real time
- [R2440](R2440.md) A test that passes in a later try is `flaky`

### Tests / Snapshots

- [R2441](R2441.md) `expect_snapshot(x)` compares a text with a file
- [R2442](R2442.md) Where a snapshot is stored
- [R2443](R2443.md) A missing snapshot is written
- [R2444](R2444.md) A different text fails the test
- [R2445](R2445.md) Two tests don't share a snapshot

### Tests / Running tests

- [R2446](R2446.md) `tsootr test` checks the package and runs its tests
- [R2447](R2447.md) `tsootr test <text>` chooses tests by name
- [R2448](R2448.md) The clock of a test is virtual
- [R2449](R2449.md) An `@integration` test with `Clock` has the real clock
- [R2450](R2450.md) The exit status of `tsootr test`
- [R3158](R3158.md) `tsootr test --cpu` runs the tests at a processor level

## Calling C

How a package calls functions of a C library. The [reference](../reference/README.md#calling-c) explains these rules with examples, and [std/interop](../std/interop.md) has the types for text and objects of C. This part isn't frozen, and can change with every version.

### Calling C / Declarations

- [R2501](R2501.md) `@extern(c, "name")` declares a function of C
- [R2502](R2502.md) A package asks for calls of C
- [R2503](R2503.md) A function of C is declared in a module
- [R2504](R2504.md) What a declaration of C can't have
- [R2505](R2505.md) `@extern` and a body exclude each other
- [R2506](R2506.md) A function of C is used like any other
- [R2507](R2507.md) The author answers for the declaration

### Calling C / Types

- [R2508](R2508.md) What a parameter of C can be
- [R2509](R2509.md) What a function of C can return
- [R2510](R2510.md) The numbers of C
- [R2511](R2511.md) The address of bytes is never null
- [R2512](R2512.md) C changes only the bytes of the builder
- [R2513](R2513.md) No parameter of C is `own`

### Calling C / Libraries

- [R2514](R2514.md) `libs` names the libraries
- [R2515](R2515.md) The system loads the libraries when the program starts
- [R2516](R2516.md) Only a program that can call C needs a library
- [R2517](R2517.md) A function with several versions is the one that C takes
- [R2518](R2518.md) An object file leaves the functions open
- [R2519](R2519.md) Calls of C work with glibc on Linux

### Calling C / Calls

- [R2520](R2520.md) C runs on a stack of the thread
- [R2521](R2521.md) A call of C stops its worker
- [R2522](R2522.md) `@blocking` is for functions of C that take long
- [R2523](R2523.md) A `@blocking` function keeps nothing for its thread
- [R2524](R2524.md) A cancelled task waits for its call of C
- [R2525](R2525.md) A program with C ends like one in C

### Calling C / What C has to keep

The author of the package makes sure of these.

- [R2526](R2526.md) C doesn't keep an address of a value
- [R2527](R2527.md) C changes only what is `mut` or its own
- [R2528](R2528.md) Several tasks can use one `Handle` at once
- [R2529](R2529.md) C returns normally
- [R2530](R2530.md) C can't call a function of Tsootr

### Calling C / Running and testing

- [R2531](R2531.md) A program that can call C is compiled to run
- [R2532](R2532.md) A test that can call C is a process of its own
- [R2533](R2533.md) A compiled test has one worker
- [R2534](R2534.md) C can't run during compilation

## Programs without a system

What a kernel, a boot loader or the program of a small device can use, and what it supplies itself. The [reference](../reference/README.md#programs-without-a-system) explains these rules with examples. The target isn't frozen, and can change with every version.

### Programs without a system / The image

- [R2601](R2601.md) `--target none-x64` builds a program without a system
- [R2602](R2602.md) Such a package has system code
- [R2603](R2603.md) `[image]` says where the program is in memory
- [R2604](R2604.md) `main` never returns
- [R2605](R2605.md) `sys.start_value()` is what the loader passed
- [R2606](R2606.md) What the loader prepares
- [R2607](R2607.md) The program has its own stack before `main`
- [R2608](R2608.md) No memory below the stack pointer is used
- [R2609](R2609.md) A program with several stacks saves three numbers
- [R2610](R2610.md) One processor runs the program

### Programs without a system / What works

- [R2611](R2611.md) Everything that is only computation works
- [R2612](R2612.md) What needs a system is an error
- [R2613](R2613.md) `main` holds no capability
- [R2614](R2614.md) Only code that the program reaches counts
- [R2615](R2615.md) The tests of such a package run on this computer
- [R2616](R2616.md) `tsootr run` refuses a program without a system

### Programs without a system / Memory

- [R2617](R2617.md) A function with `@supplies(pages)` gives memory
- [R2618](R2618.md) A program without it can't allocate
- [R2619](R2619.md) The report of a contract then shows no values
- [R2620](R2620.md) The function that gives memory can't allocate
- [R2621](R2621.md) The runtime uses memory again
- [R2622](R2622.md) No memory is a fatal error

### Programs without a system / The end

- [R2623](R2623.md) A function with `@supplies(panic)` ends the program
- [R2624](R2624.md) When it is called
- [R2625](R2625.md) What a report has
- [R2626](R2626.md) A report doesn't allocate
- [R2627](R2627.md) After a fatal error, the function has its own stack
- [R2628](R2628.md) At most eight panics wait for each other

### Programs without a system / Supplied functions

- [R2629](R2629.md) The form of a supplied function
- [R2630](R2630.md) `@supplies` stands in a package with system code
- [R2631](R2631.md) A program has at most one function for each
- [R2632](R2632.md) On a target with a system, `@supplies` has no effect

### Programs without a system / Instructions of the processor

- [R2633](R2633.md) `std/sys` has functions for single instructions
- [R2634](R2634.md) Other targets have only `cpuid`
- [R2635](R2635.md) The number of a control register is known during compilation
- [R2636](R2636.md) A port has `UInt8`, `UInt16` or `UInt32`
- [R2637](R2637.md) The compiler keeps these instructions in order
- [R2638](R2638.md) Some instructions are a fence for the compiler
- [R2639](R2639.md) `wait_for_interrupt` misses no interrupt
- [R2640](R2640.md) `interrupts_on` is a `@system` function

### Programs without a system / Interrupts

- [R2641](R2641.md) `@interrupt` marks a function for an interrupt
- [R2642](R2642.md) `@interrupt` stands in a package with system code
- [R2643](R2643.md) `sys.interrupt_entry(f)` gives the address for the table
- [R2644](R2644.md) The author answers for the table of interrupts
- [R2645](R2645.md) The interrupted code doesn't notice an interrupt
- [R2646](R2646.md) `sys.Interrupted` has what the processor saved
- [R2647](R2647.md) `at.go_on_with(next)` changes where the code goes on
- [R2648](R2648.md) The stack of an interrupt isn't checked
- [R2649](R2649.md) The function of an interrupt can't allocate
- [R2650](R2650.md) A panic in an interrupt is a fatal error
- [R2651](R2651.md) The function of an interrupt can be called

## Grammar

How the text of a program is read: comments, literals, words, and forms that could mean two things. The [grammar](../reference/README.md#grammar) itself is a page of the reference. How statements end and what an identifier is, is in [names](#names).

### Grammar / The text

- [R2701](R2701.md) A program follows the grammar
- [R2702](R2702.md) A line break is a space
- [R2742](R2742.md) A mark at the start of a file is ignored
- [R2746](R2746.md) Code nests at most 200 levels deep
- [R2703](R2703.md) `//` begins a comment until the end of the line
- [R2704](R2704.md) `/*` and `*/` can be inside each other
- [R2705](R2705.md) `///` documents the declaration after it
- [R2744](R2744.md) `///` without a declaration after it has no effect

### Grammar / Numbers

- [R2706](R2706.md) A whole number has one of four forms
- [R2707](R2707.md) `_` separates digits
- [R2708](R2708.md) A number with a fraction has digits on both sides
- [R2709](R2709.md) A decimal number with a unit is a `Duration`
- [R2743](R2743.md) A `Duration` is rounded to nanoseconds

### Grammar / Texts

- [R2710](R2710.md) A text in `"` ends on its line
- [R2711](R2711.md) The escapes in a text
- [R2712](R2712.md) `{…}` in a text inserts a value
- [R2713](R2713.md) A format can follow the value
- [R2714](R2714.md) `"""` begins a text that can have several lines
- [R2715](R2715.md) The indentation of such a text isn't part of it
- [R2745](R2745.md) A tab in the indentation counts as one character
- [R2741](R2741.md) A line break in a text is `\n`
- [R2716](R2716.md) `r"…"` and `r"""…"""` contain no escapes and no values
- [R2717](R2717.md) `re"…"` is read like `r"…"`
- [R2718](R2718.md) A tag touches its text

### Grammar / Characters and bytes

- [R2719](R2719.md) A `Char` is one character in `'`
- [R2720](R2720.md) `b"…"` is a `Bytes`, and `b'…'` a `Byte`
- [R2721](R2721.md) `\x` is one byte

### Grammar / Forms that could mean two things

- [R2722](R2722.md) When `<` opens type arguments in an expression
- [R2723](R2723.md) `[` never opens type arguments
- [R2724](R2724.md) A `{` after a condition opens the block
- [R2725](R2725.md) A `{…}` before another `{` is a struct literal
- [R2726](R2726.md) A statement that ends with a block ends there
- [R2727](R2727.md) `.Name` after an arm with a block is a new arm
- [R2728](R2728.md) The list after `fails` or `with` in a function type
- [R2729](R2729.md) `break name` is a label if there is a loop with it
- [R2730](R2730.md) `fn` before `(` or `[` begins a closure
- [R2731](R2731.md) The body of a short closure goes as far as it can
- [R2732](R2732.md) `s.spawn` starts a task, and `s.spawn(…)` calls a method
- [R2733](R2733.md) The clauses of a function have a fixed order
- [R2734](R2734.md) `!` stands before a value or in `!=`
- [R2740](R2740.md) The parts of an import path

### Grammar / Words

- [R2735](R2735.md) The reserved words
- [R2736](R2736.md) Some words are special in one place only
- [R2737](R2737.md) Words of other languages are ordinary names
- [R2738](R2738.md) A form of another language is an error that helps
- [R2739](R2739.md) `bench` and `fuzz` aren't checked yet

## Runtime

What every program contains: tasks, memory and panics while it runs. The [reference](../reference/README.md#runtime) explains it. How the runtime does this isn't fixed and can change with every version. In which order values are destroyed is in [the life of a value](#life-of-a-value).

### Runtime / Tasks

- [R2801](R2801.md) A program has several workers
- [R2802](R2802.md) A task that computes gives way to others
- [R2803](R2803.md) A task that waits leaves its worker to others
- [R2804](R2804.md) The order in which tasks run isn't fixed
- [R2805](R2805.md) `TSOOTR_IO` chooses how files are read on Linux

### Runtime / The end of a program

- [R2806](R2806.md) The exit status of a program
- [R2807](R2807.md) An error of `main` is printed
- [R2808](R2808.md) The report of a panic
- [R2812](R2812.md) A deadlock ends the program
- [R2809](R2809.md) A fatal error ends the program at once
- [R2810](R2810.md) A signal cancels the program
- [R2811](R2811.md) A program can show its tasks

## The tool

What `tsootr.toml` says and what the commands do. The [reference](../reference/README.md#the-tool) lists the commands. They aren't frozen, and can change with every version; the format of `tsootr.toml` is.

### The tool / `tsootr.toml`

- [R2901](R2901.md) The sections of `tsootr.toml`
- [R2902](R2902.md) `[package]` is required
- [R2903](R2903.md) A version of a dependency has one to three numbers
- [R2904](R2904.md) The programs of a package
- [R2905](R2905.md) The modules of a package are under `src/`
- [R2906](R2906.md) `*_test.tsr` files are only for tests

### The tool / Building

- [R2907](R2907.md) `tsootr build` checks, then writes the programs
- [R2908](R2908.md) `--emit=obj` writes an object file
- [R2909](R2909.md) `--strip` leaves out what a debugger needs
- [R2910](R2910.md) `--target` chooses the system of the program
- [R2911](R2911.md) The same source gives the same program
- [R2912](R2912.md) `--release` builds a faster program
- [R2913](R2913.md) A release build checks no contract
- [R2914](R2914.md) A release build does the same otherwise
- [R2915](R2915.md) A release build reports the same errors
- [R3154](R3154.md) A calculation with bits has no hidden branch
- [R3155](R3155.md) `@multiversion` compiles a function for several processor levels
- [R3156](R3156.md) A version for a level includes the functions that it calls
- [R3157](R3157.md) The processor and `TSOOTR_CPU` decide which version runs
- [R2916](R2916.md) `gdb` shows a program by its source
- [R2917](R2917.md) A program has a script that shows its values

### The tool / Checking and running

- [R2918](R2918.md) `tsootr check` reports every error
- [R2919](R2919.md) A check includes the tests
- [R2920](R2920.md) Errors of the grammar are reported alone
- [R2921](R2921.md) `--format json` writes one object for each error
- [R2922](R2922.md) The exit status of a command
- [R2923](R2923.md) `tsootr run` checks and runs a program
- [R2924](R2924.md) `tsootr run` and a built program do the same
- [R2925](R2925.md) `--contracts` chooses the contracts that are checked
- [R2926](R2926.md) `tsootr test --docs` tests the examples of documentation
- [R2927](R2927.md) `tsootr test --json` writes one object for each test
- [R2928](R2928.md) `tsootr fmt` writes the one layout
- [R2929](R2929.md) `TSOOTR_STD` names another standard library
- [R2949](R2949.md) The standard library is beside the compiler
- [R2930](R2930.md) A command that isn't built is refused

### The tool / `tsootr audit --system`

- [R2931](R2931.md) The list has each mark of system code
- [R2932](R2932.md) The list has every package with system code
- [R2933](R2933.md) The list counts the lines of system code
- [R2934](R2934.md) Tests and the standard library are left out
- [R2935](R2935.md) The list needs files that can be read
- [R2936](R2936.md) The list as JSON

### The tool / `tsootr audit --caps`

- [R2937](R2937.md) The list has the capabilities of a program
- [R2938](R2938.md) The list compares them with the `with` of `main`
- [R2939](R2939.md) The list has the packages that need no capability
- [R2940](R2940.md) The program has no errors
- [R2941](R2941.md) The list as JSON

### The tool / Lints

- [R2942](R2942.md) A lint reports what is probably a mistake
- [R2943](R2943.md) A lint has a level
- [R2944](R2944.md) The lints and their levels
- [R2945](R2945.md) `[lints]` names only lints that exist
- [R2946](R2946.md) What `unread-variable` reports
- [R2947](R2947.md) What `prefer-val` reports
- [R2948](R2948.md) Lints leave out the code of derives

## Versions

What a version of Tsootr promises. The language is *frozen* since version 0.0.1: its core changes only in the ways of this page.

### Versions / Numbers

- [R3001](R3001.md) Everything has one version
- [R3002](R3002.md) Before 1.0.0, only the last number grows
- [R3003](R3003.md) The change log names each change
- [R3004](R3004.md) From 1.0.0 on, a program keeps working

### Versions / The core

- [R3005](R3005.md) What belongs to the core
- [R3006](R3006.md) What doesn't belong to the core

### Versions / Changes of the core

- [R3007](R3007.md) The core changes in three ways
- [R3008](R3008.md) The core is broken only for a mistake in the language
- [R3009](R3009.md) A new keyword or prelude name needs an edition
- [R3010](R3010.md) A new method in the prelude is an addition
- [R3011](R3011.md) A new lint that warns is an addition

## Layout

How `tsootr fmt` writes code ([R0102](R0102.md)). There are no options, and no comment turns it off.

### Layout / What it does to a file

- [R3101](R3101.md) A level is 4 spaces
- [R3102](R3102.md) A line has at most 100 characters
- [R3103](R3103.md) Lines end without spaces
- [R3104](R3104.md) A file with a syntax error isn't changed
- [R3105](R3105.md) The layout doesn't depend on how the code was laid out
- [R3106](R3106.md) Formatting changes only spaces, commas and the order of imports
- [R3107](R3107.md) One blank line stays
- [R3108](R3108.md) Some blank lines are removed
- [R3109](R3109.md) A blank line follows the imports

### Layout / Comments

- [R3110](R3110.md) A comment on a line of its own stays there
- [R3111](R3111.md) A comment behind code stays behind it
- [R3112](R3112.md) Comments behind code stand in one column
- [R3113](R3113.md) A `/* … */` stays where it is
- [R3114](R3114.md) The text of a comment is never changed

### Layout / Spaces

- [R3115](R3115.md) A space stands on both sides of an operator between two values
- [R3116](R3116.md) A space follows `,`, `:` and `;`
- [R3117](R3117.md) No space stands inside `( )`, `[ ]` and `< >`
- [R3118](R3118.md) A space stands inside `{ }` on one line
- [R3119](R3119.md) No space stands around `.`, `?.`, `..` and `..=`
- [R3120](R3120.md) A space stands between two words

### Layout / Where lines end

- [R3121](R3121.md) A form is on one line if it fits
- [R3122](R3122.md) A broken list has a line for each part
- [R3123](R3123.md) A broken list of numbers fills its lines
- [R3124](R3124.md) A blank line between two parts breaks a list
- [R3125](R3125.md) The last argument can have the ends of the lines
- [R3126](R3126.md) A tuple with one part keeps its comma
- [R3127](R3127.md) Attributes and invariants break a struct or a variant
- [R3128](R3128.md) The body of a declaration is always broken
- [R3129](R3129.md) Another block is on one line if one statement is in it
- [R3130](R3130.md) The branches of an `if` are all on one line, or none is
- [R3131](R3131.md) Members and arms have lines of their own
- [R3132](R3132.md) A comma follows an arm
- [R3133](R3133.md) A `catch` with one arm can be on one line
- [R3134](R3134.md) A line begins with the operator
- [R3135](R3135.md) A line begins with the `|` between patterns
- [R3136](R3136.md) Three calls or more have a line each
- [R3137](R3137.md) The first call stays with a short name
- [R3138](R3138.md) `fails` and `with` stay on the line of the function
- [R3139](R3139.md) Otherwise each clause has a line
- [R3140](R3140.md) `=> value;` follows the function on its line
- [R3141](R3141.md) Each attribute of a declaration has a line

### Layout / Imports

- [R3142](R3142.md) Imports stand in three groups
- [R3143](R3143.md) A group is sorted by path
- [R3144](R3144.md) The names in an import are sorted
- [R3145](R3145.md) A comment above an import moves with it
- [R3146](R3146.md) An import that nothing uses stays

### Layout / What is never changed

- [R3147](R3147.md) Texts are never changed
- [R3148](R3148.md) The code in a `quote` isn't changed
