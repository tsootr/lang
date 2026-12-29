# Grammar

Every form of the language, in EBNF. What a form means is in the [rules](../rules/README.md). How its text is read, and what happens where it could mean two things, is in [the rules of the grammar](../rules/27-grammar.md) (`R27xx`).

`X?` is optional, `X*` stands for zero or more, `X+` for one or more, `( )` is a group, `|` separates alternatives, and `'tok'` is written as it stands. `sep(X, S)` means `X (S X)* S?`. A line break is a space (R2702).

## Tokens

```ebnf
ident        = (letter | '_') (letter | digit | '_')* ;      (* ASCII *)
int_lit      = dec_lit | '0x' hex+ | '0o' oct+ | '0b' bin+ ; (* '_' between two digits: R2707 *)
float_lit    = dec_lit '.' dec_lit exponent? | dec_lit exponent ;
duration_lit = (int_lit | float_lit) ('ns' | 'us' | 'ms' | 's' | 'm' | 'h' | 'd') ;   (* R2709 *)
char_lit     = "'" (char | escape) "'" ;
byte_lit     = "b'" (ascii_char | escape | byte_escape) "'" ;    (* R2721 *)
bytes_lit    = 'b"' (ascii_char | escape | byte_escape)* '"' ;   (* R2720 *)
str_lit      = '"' (char | escape | interp)* '"'
             | '"""' (char | escape | interp | newline)* '"""'
             | 'r"' char* '"'
             | 'r"""' (char | newline)* '"""' ;
tagged_str   = ident str_lit ;                 (* sql"…"; the tag and the text touch: R2718 *)
(* In html"…" and xml"…", the format adds (std/html, std/xml; components and slots only in HTML):
   attribute   = name | name '=' (quoted_text | '{' expr '}') | ':for={' pattern 'in' expr '}' | ':if={' expr '}' | ':else' | '{..' expr '}'
   component   = '<.' path attribute* ('/>' | '>' content '</.' path '>')
   slot        = '<:' ident '>' content '</:' ident '>'                                        *)
interp       = '{' expr (':' fmt_spec)? '}' ;
fmt_spec     = '?' | '#?' | (char? ('<' | '>' | '^') digit+ | '0'? digit+)? ('.' digit+)? ('x' | 'X' | 'b' | 'o' | 'e')? ;
                                               (* not empty: R2713 *)
escape       = '\' ('n'|'t'|'r'|'0'|'\'|'"'|"'"|'{'|'}') | '\u{' hex+ '}' ;
byte_escape  = '\x' hex hex ;                   (* R2721 *)
comment      = '//' ... newline | '/*' ... '*/' ;   (* R2704 *)
doc_comment  = '///' ... newline | '//!' ... newline ;
```

## Items

```ebnf
file         = import* item* ;
import       = 'import' path ('.' '{' sep(ident ('as' ident)?, ',') '}')? ('as' ident)? ';' ;
path         = '~' ('/' segment)* | segment ('/' segment)* ;   (* `~` = root of the current package *)
segment      = name (('.' | '-') name)* ;      (* no whitespace inside a segment: `github.com`, `my-lib` *)
name         = ident | keyword ;               (* a directory may be named like a keyword *)

item         = attribute* visibility? ( fn_decl | struct_decl | enum_decl | trait_decl
             | impl_decl | type_alias | const_decl | contract_decl | derive_decl | test_decl | bench_decl | fuzz_decl ) ;
visibility   = 'pub' ('(' 'pkg' ')')? ;
attribute    = '@' ident ('(' sep(attr_arg, ',') ')')?          (* one attribute *)
             | '@' '{' sep(attr_entry, ',') '}' ;              (* block: several attributes *)
attr_entry   = ident (':' ( '(' sep(attr_arg, ',') ')' | expr ))? ;   (* name / name: value / name: (args) *)
attr_arg     = (ident ':')? expr | ident ;                     (* `len: 1..100`, `"use X"`, `skip` *)

fn_decl      = 'comptime'? 'fn' name generics? '(' sep(param, ',')? ')' '->' type
               fails_clause? effects? where_clause? contract* fn_body ;   (* R2733 *)
fn_body      = block | '=>' expr ';' ;               (* single-expression body, as in short closures *)
param        = ('comptime' | convention)? ident ':' type ('=' expr)? ;   (* R0422 *)
convention   = 'mut' | 'own' ;
self_param   = convention? 'self' ;            (* first parameter of a method *)
fails_clause = 'fails' sep(type, ',') ;
effects      = 'with' sep(type, ',') ;
contract     = ('requires' | 'ensures') sep(clause, ',') ;
clause       = expr ('else' expr)? ;                 (* the message: R1706 *)
contract_decl = 'contract' ident generics? '(' sep(self_param | param, ',')? ')'
               ( '=' clause ';' | '{' (clause ';')* '}' ) ;   (* params: default convention only *)
generics     = '<' sep(ident (':' bounds)? ('=' type)? | 'comptime' ident ':' 'Int', ',') '>' ;   (* a default only for a trait or a function: R2312 *)
bounds       = type ('+' type)* ;
where_clause = 'where' sep(type ':' bounds, ',') ;

struct_decl  = 'struct' ident generics? where_clause? ( '{' field_list '}' | '(' sep(type, ',') ')' ';' | ';' ) ;
field_list   = sep(field | invariant, ',') ;
field        = attribute* visibility? name ':' type ('=' expr)? ;
invariant    = 'invariant' clause ;

enum_decl    = 'enum' ident generics? '{' sep(variant, ',')? '}' ;
variant      = attribute* (ident | 'none') ( '(' sep(vfield, ',') ')' )? ('=' int_lit)? ;   (* `none`: the variant of `Option` *)
vfield       = attribute* (name ':')? type ;

trait_decl   = 'capability'? 'trait' ident generics? (':' bounds)? '{' trait_item* '}' ;
trait_item   = fn_sig contract* (fn_body | ';') | 'type' ident (':' bounds)? ('=' type)? ';'
             | 'val' ident ':' type ('=' expr)? ';' | contract_decl ;

impl_decl    = 'impl' generics? (type 'for')? type effects? where_clause? '{' impl_item* '}' ;
impl_item    = attribute* visibility? (fn_decl | subscript_decl | 'val' ident ':' type '=' expr ';' | contract_decl | 'type' ident '=' type ';') ;
subscript_decl = 'subscript' '(' self_param (',' param)+ ')' '->' type block ;

type_alias   = 'type' ident generics? '=' type ';' ;
const_decl   = 'val' ident (':' type)? '=' expr ';' ;     (* module level: compile-time evaluated *)
derive_decl  = 'derive' ident '(' ident ':' 'Type' ')' '->' 'Impl'
               ('attrs' '{' sep(ident ':' type ('=' expr)?, ',') '}')? block ;

test_decl    = 'test' ( 'group' str_lit '{' (item)* '}'
                      | str_lit ('for' pattern 'in' expr ('where' expr)?)? effects? block ) ;
bench_decl   = 'bench' str_lit block ;
fuzz_decl    = 'fuzz' str_lit '(' sep(param, ',') ')' block ;
```

## Types

```ebnf
type         = base_type ('+' base_type)* ;         (* `A + B`: a value with both traits. In `bounds`, `+` separates the traits *)
base_type    = path type_args?                       (* List<Int>, http.Router *)
             | '(' sep(type, ',')? ')'                (* tuple / unit *)
             | '[' type ';' expr ']'                  (* fixed array *)
             | 'fn' '(' sep(convention? type, ',')? ')' '->' type fails_clause? effects?   (* R2728 *)
             | 'Self' | 'Never' ;
type_args    = '<' sep(type | int_lit | ident | ident '=' type, ',') '>' ;   (* `Item = T` names an associated type; in expressions: R2722 *)
```

## Statements

```ebnf
block        = '{' stmt* expr? '}' ;                  (* trailing expr = the tail value *)
stmt         = ';'                                    (* does nothing *)
             | (decl_stmt | assign | expr | defer_kw expr) ';'
             | block_like | defer_kw block | guard_stmt | item ;   (* without a visibility: R1249 *)
block_like   = if_expr | match_expr | loop_expr | for_stmt | while_stmt
             | scope_expr | using_expr | select_expr | 'spawn' block | measure
             | system_block | block ;                    (* no ';' needed as a statement *)
decl_stmt    = ('val' | 'mut') pattern (':' type)? ('=' expr)? ;
assign       = (place | '_') assign_op expr ;           (* `_ = f();` discards a value; `_` takes only '=' *)
assign_op    = '=' | '+=' | '-=' | '*=' | '/=' | '%=' | '+%=' | '-%=' | '*%='
             | '&=' | '|=' | '^=' | '<<=' | '>>=' ;
guard_stmt   = 'guard' expr 'else' block ;
defer_kw     = 'defer' | 'errdefer' ;
```

## Expressions

```ebnf
expr         = 'try' expr ('context' str_lit)?
             | 'fail' expr
             | 'return' expr?
             | 'break' label? expr? | 'continue' label?
             | 'spawn' (expr | block)
             | 'comptime' expr                    (* includes `comptime assert(…)` and `comptime.embed_file(…)` *)
             | catch_expr ;
catch_expr   = binary ('catch' ( ident block | '{' match_arms '}' postfix_op* | binary ))* ;   (* arms may use type patterns *)
binary       = unary (binop unary)* ('is' pattern)? ; (* precedence: R2136 *)
unary        = ('-' | '!' | '~' | '&') unary | postfix ;
postfix      = primary postfix_op* ( '.' 'spawn' expr )?
             | primary postfix_op* '.' 'spawn' block postfix_op* ;   (* `s.spawn work()` *)
postfix_op   = '.' name | '.' int_lit | '?.' name | '?.' int_lit | type_args
             | '(' args? ')' | '[' args ']' ;
args         = sep((ident ':')? expr, ',')
             | expr ',' pattern ','? ;                (* after `expect_err` and `expect_match` *)

primary      = literal | ident | 'self' | 'Self' | path
             | '.' ident ('(' args? ')')?                 (* contextual variant .Foo(..) *)
             | struct_lit | list_lit | map_lit | tuple | closure
             | if_expr | match_expr | loop_expr | for_stmt | while_stmt
             | scope_expr | timeout_expr | race_expr | select_expr | using_expr | quote_expr
             | measure | system_block | block ;

struct_lit   = path '{' sep(ident | name ':' expr | '..' expr, ',')? '}' ;
list_lit     = '[' sep(expr, ',')? ']'
             | '[' expr ';' expr ']' ;                (* fixed array of copies: [0; 32] *)
map_lit      = '[' ':' ']' | '[' sep(expr ':' expr, ',') ']' ;
closure      = 'fn' capture_list? '(' sep(convention? pattern (':' type)?, ',')? ')'   (* a pattern that matches every value *)
               ( '->' type fails_clause? block       (* full form: all types written *)
               | '=>' (expr | assign)                 (* short form: result inferred *)
               | fails_clause? block ) ;              (* the same with a block *)
capture_list = '[' sep(ident ('=' expr)?, ',') ']' ;

if_expr      = 'if' expr block ('else' (if_expr | block))? ;
match_expr   = 'match' '&'? expr '{' match_arms '}' ;
match_arms   = (pattern ('if' expr)? '=>' ((expr | assign) ',' | block_like ','?))* ;   (* last comma optional *)
label        = ident ':' ;
loop_expr    = label? 'loop' block ;
for_stmt     = label? 'parallel'? ('(' args ')')? 'for' ('mut')? sep(pattern, ',') 'in' ('own')? expr block ;
                                                      (* `for i, x in …` means `for (i, x) in …` *)
while_stmt   = label? 'while' expr block ;
scope_expr   = 'scope' ('as' ident)? block ;
timeout_expr = 'timeout' '(' expr ')' block ;
race_expr    = 'race' block ;
measure      = 'measure' block ;                      (* in a `bench` *)
select_expr  = 'select' '{' sep(select_arm, ',') '}' ;
select_arm   = (pattern '=' expr | 'after' '(' expr ')' | 'default') '=>' (expr | block) ;
using_expr   = 'using' sep(ident '=' expr, ',') block ;
system_block = '@' 'system' block ;                  (* R1907 *)
quote_expr   = 'quote' '{' quote_part* '}' ;
quote_part   = '{' expr '}'                           (* an insertion: no space after the '{' *)
             | '(' quote_part* ')' | '[' quote_part* ']' | '{' quote_part* '}'
             | (* any other token *) ;
```

## Patterns

```ebnf
pattern      = alt_pat ;
alt_pat      = sub_pat ('|' sub_pat)* ;
sub_pat      = (ident '@')? atom_pat ;
atom_pat     = literal | range_pat | '_' | ident
             | ident '(' sep(field_pat, ',') ')'       (* Variant(a, b) / some(x) / ok(v) / Rgb(r, g, b) *)
             | '.' ident ('(' sep(field_pat, ',') ')')?
             | path '{' sep(ident (':' pattern)?, ',') (',' '..')? '}'
             | ident ('.' ident)+                       (* a struct without fields, through its module *)
             | '(' sep(pattern, ',') ')'
             | '[' sep(pattern | '..', ',')? ']'
             | 'none'
             | 'mut' ident ;                          (* in `match &x`, `&x is …` *)
field_pat    = (name ':')? pattern | '..' ;
range_pat    = literal ('..=' | '..') literal ;
```

## Words

The reserved words are in R2735. They can't name a variable, a type or a module, but they can name a function, a method or a field, which stands after a `.` (R0119):

```tsootr
struct Token { type: Int }
val t = Token { type: 1 };
println(t.type);
// Output: 1
```

Other words are special in one place only (R2736), such as `context` after `try`. Words of other languages are ordinary names (R2737), but their forms are errors that say what to write instead (R2738):

```tsootr compile_fail E0001
let x = 1;
```

## Texts

A text in `"""` can have several lines. Its indentation isn't part of it (R2715):

```tsootr
val s = """
    first
      second
    """;
print(s);
// Output:
// first
//   second
```

A raw text keeps `\` and `{` as they are (R2716), and bytes can have any value (R2721):

```tsootr
println(r"\d{3}");
println(b"\xE0a".len());
// Output:
// \d{3}
// 2
```

## Two meanings

`<` opens type arguments only if a matching `>` and one of a few symbols follow (R2722). Parentheses make a comparison of it:

```tsootr
fn both(a: Bool, b: Bool) -> Bool => a && b;
val (a, b, c, d) = (1, 2, 4, 3);
println(both((a < b), c > (d)));
// Output: true
```

After a condition, `{` opens the block, so a struct literal needs parentheses (R2724):

```tsootr
@derive(Eq)
struct Point { x: Int }
val p = Point { x: 0 };
if p == (Point { x: 0 }) { println("origin"); }
// Output: origin
```

An `if` or a `match` at the start of a statement ends at its `}` (R2726), and `.B` on the next line begins a new arm (R2727).
