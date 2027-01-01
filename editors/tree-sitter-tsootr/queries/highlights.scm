; Colours for Tsootr. Later patterns win over earlier ones.
; `update.sh` copies this file to the plugin for Neovim, and with the names of Zed to the extension.

; Texts, and the values in them, which have their own colours
[(string) (raw_string) (byte_string)] @string
(interpolation (_) @none)

; Names
(identifier) @variable
(field_identifier) @property
(type_identifier) @type
(case_identifier) @constant
(namespace) @module
(attribute_name) @attribute
(system_mark) @attribute
(label) @label
(wildcard) @variable.builtin
(self) @variable.builtin

; A name that begins with a capital letter is a type, and one with only capital letters a constant.
((identifier) @type (#match? @type "^[A-Z]"))
((identifier) @constant (#match? @constant "^[A-Z][A-Z0-9_]+$"))
((type_identifier) @type.builtin
  (#match? @type.builtin "^(Int|Int8|Int16|Int32|Int64|Int128|UInt|UInt8|UInt16|UInt32|UInt64|UInt128|Byte|Float|Float16|Float32|Float64|BFloat16|Bool|Char|Str|Bytes|List|Map|Set|Option|Result|SinglePtr|SharedPtr|SyncSharedPtr|WeakPtr|CheckedPtr|Duration|Never|Self)$"))

; Declarations
(function_declaration name: (identifier) @function)
(contract_declaration name: (identifier) @function)
(parameter name: (identifier) @variable.parameter)
(closure_parameter pattern: (identifier) @variable.parameter)
(named_argument name: (identifier) @variable.parameter)
(type_parameter name: (type_identifier) @type)
(import_name name: (identifier) @type (#match? @type "^[A-Z]"))

; Calls
(call_expression function: (identifier) @function.call)
(call_expression function: (field_expression field: (field_identifier) @function.method.call))
(call_expression function: (generic_expression value: (identifier) @function.call))
(call_expression function: (generic_expression value: (field_expression field: (field_identifier) @function.method.call)))
(call_expression function: (identifier) @type (#match? @type "^[A-Z]"))
((call_expression function: (identifier) @function.builtin)
  (#match? @function.builtin "^(some|ok|err|print|println|eprint|eprintln|assert|panic|todo|unreachable|expect|expect_eq|expect_err|expect_match)$"))
(tagged_string tag: (identifier) @function.macro)
; `Shape.Circle`
(field_expression field: (field_identifier) @constant (#match? @constant "^[A-Z]"))

; Values
(number) @number
(duration) @number
(boolean) @boolean
(none) @constant.builtin
(character) @character
(escape_sequence) @string.escape
(format) @string.special
(interpolation ["{" "}"] @punctuation.special)

; Comments
[(line_comment) (block_comment)] @comment
(doc_comment) @comment.documentation

; Words
["fn" "subscript" "contract" "derive" "test" "bench" "fuzz" "group"] @keyword.function
["struct" "variant" "trait" "impl" "type" "capability" "attrs"] @keyword.type
["export" "package" "readonly" "opaque" "helper" "comptime" "mut" "own" "val"] @keyword.modifier
["if" "else" "match" "guard" "select" "after" "default"] @keyword.conditional
["for" "while" "loop" "break" "continue" "parallel"] @keyword.repeat
["return" "yield"] @keyword.return
["try" "catch" "fail" "fails" "context" "defer" "errdefer"] @keyword.exception
["spawn" "scope" "race" "timeout"] @keyword.coroutine
["with" "where" "using" "requires" "ensures" "invariant" "quote" "measure"] @keyword
["in" "is" "as"] @keyword.operator
"import" @keyword.import

; Signs
["+" "-" "*" "/" "%" "+%" "-%" "*%" "=" "+=" "-=" "*=" "/=" "%=" "+%=" "-%=" "*%=" "&=" "|=" "^=" "<<=" ">>="
 "==" "!=" "<=" ">=" "&&" "||" "!" "&" "|" "^" "~" "<<" ">>" "??" "?." ".." "..=" "->" "=>"] @operator
(binary_expression operator: ["<" ">"] @operator)
["(" ")" "[" "]" "{" "}"] @punctuation.bracket
(type_arguments ["<" ">"] @punctuation.bracket)
(type_parameters ["<" ">"] @punctuation.bracket)
["." "," ";" ":"] @punctuation.delimiter
"@" @attribute
