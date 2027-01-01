" Settings for Tsootr files, in Neovim and Vim.
if exists('b:did_ftplugin') | finish | endif
let b:did_ftplugin = 1

setlocal commentstring=//\ %s
setlocal comments=s1:/*,mb:*,ex:*/,:///,://!,://
setlocal formatoptions-=t formatoptions+=croql
setlocal expandtab shiftwidth=4 softtabstop=4
setlocal suffixesadd=.tsr
silent! compiler tsootr

let b:undo_ftplugin = 'setlocal commentstring< comments< formatoptions< expandtab< shiftwidth< softtabstop< suffixesadd< makeprg< errorformat<'

" With the parser (`:TsootrInstall`), Neovim knows the grammar. Without it, syntax/tsootr.vim colours the file.
if has('nvim')
  lua require('tsootr').start()
endif
