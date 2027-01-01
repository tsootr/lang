" `:make` checks the package, and `:copen` lists its errors.
if exists('current_compiler') | finish | endif
let current_compiler = 'tsootr'

CompilerSet makeprg=tsootr\ check\ $*
CompilerSet errorformat=%Eerror[E%n]:\ %m,%Wwarning[%.%#]:\ %m,%Eerror:\ %m,%Wwarning:\ %m,%C\ %#-->\ %f:%l:%c,%C%.%#,%-G%.%#
