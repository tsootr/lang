" Colours for Tsootr without tree-sitter, in Neovim and Vim.
if exists('b:current_syntax') | finish | endif

syn keyword tsootrKeyword fn subscript contract derive test bench fuzz struct variant trait impl type capability
syn keyword tsootrKeyword with where using requires ensures invariant quote fails as in is
syn keyword tsootrStorage export mut own val comptime
syn match   tsootrStorage "\<\%(readonly\|opaque\)\ze\s\+struct\>"
syn match   tsootrStorage "\<helper\ze\s\+\%(comptime\|fn\|val\|subscript\|contract\)\>"
syn match   tsootrStorage "\%(\<export(\)\@<=package\ze)"
syn keyword tsootrConditional if else match guard select
syn keyword tsootrRepeat for while loop break continue parallel
syn keyword tsootrStatement return yield spawn scope defer errdefer
syn match   tsootrStatement "\<\%(race\|measure\)\ze\s*{"
syn keyword tsootrException try catch fail
syn keyword tsootrInclude import
syn keyword tsootrBoolean true false
syn keyword tsootrConstant none
syn keyword tsootrSelf self Self

syn match tsootrType "\<[A-Z]\w*\>"
syn match tsootrConstant "\<[A-Z][A-Z0-9_]\+\>"
syn match tsootrFunction "\%(\<fn\s\+\)\@<=\h\w*"
syn match tsootrCall "\<[a-z_]\w*\ze("
syn match tsootrAttribute "@\h\w*"
" Behind a dot, a reserved word is a name.
syn match tsootrField "\%(\.\)\@<=[a-z_]\w*"
syn match tsootrMethod "\%(\.\)\@<=[a-z_]\w*\ze("
syn match tsootrOperator "[-+*/%&|^!~<>=?]"

syn match tsootrNumber "\<\d[0-9_]*\%(\.\d[0-9_]*\)\?\%([eE][+-]\?\d[0-9_]*\)\?\%(ns\|us\|ms\|s\|m\|h\|d\)\?\>"
syn match tsootrNumber "\<0x\x[0-9a-fA-F_]*\>\|\<0o\o[0-7_]*\>\|\<0b[01][01_]*\>"

syn match  tsootrEscape contained "\\\%(x\x\{2}\|u{\x\+}\|[^u]\)\|{{\|}}"
syn region tsootrValue contained matchgroup=tsootrDelimiter start="{{\@!" end="\%(:[^{}"]*\)\?}" contains=TOP
syn region tsootrString start=+\<\h\w*"+ start=+"+ skip=+\\.+ end=+"+ oneline contains=tsootrEscape,tsootrValue
syn region tsootrString start=+\%(\<\h\w*\)\?"""+ skip=+\\.+ end=+"""+ contains=tsootrEscape,tsootrValue
syn region tsootrString start=+\<re\?"+ end=+"+ oneline
syn region tsootrString start=+\<re\?"""+ end=+"""+
syn region tsootrString start=+\<b"+ skip=+\\.+ end=+"+ oneline contains=tsootrEscape
syn match  tsootrCharacter "\<b'\%(\\\%(x\x\{2}\|u{\x\+}\|.\)\|[^'\\]\)'\|'\%(\\\%(x\x\{2}\|u{\x\+}\|.\)\|[^'\\]\)'"

syn match  tsootrComment "//.*$" contains=tsootrTodo,@Spell
syn match  tsootrDocComment "//[/!].*$" contains=tsootrTodo,@Spell
syn region tsootrComment start="/\*" end="\*/" contains=tsootrComment,tsootrTodo,@Spell
syn keyword tsootrTodo contained TODO FIXME NOTE

syn sync minlines=200

hi def link tsootrKeyword Keyword
hi def link tsootrStorage StorageClass
hi def link tsootrConditional Conditional
hi def link tsootrRepeat Repeat
hi def link tsootrStatement Statement
hi def link tsootrException Exception
hi def link tsootrInclude Include
hi def link tsootrBoolean Boolean
hi def link tsootrConstant Constant
hi def link tsootrSelf Special
hi def link tsootrType Type
hi def link tsootrFunction Function
hi def link tsootrCall Function
hi def link tsootrMethod Function
hi def link tsootrAttribute PreProc
hi def link tsootrOperator Operator
hi def link tsootrNumber Number
hi def link tsootrEscape SpecialChar
hi def link tsootrDelimiter Delimiter
hi def link tsootrString String
hi def link tsootrCharacter Character
hi def link tsootrComment Comment
hi def link tsootrDocComment SpecialComment
hi def link tsootrTodo Todo

let b:current_syntax = 'tsootr'
