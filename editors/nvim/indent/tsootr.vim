" Indentation for Tsootr: one step more than the line with the innermost open bracket.
if exists('b:did_indent') | finish | endif
let b:did_indent = 1

setlocal indentexpr=TsootrIndent()
setlocal indentkeys=0{,0},0),0],!^F,o,O
let b:undo_indent = 'setlocal indentexpr< indentkeys<'

if exists('*TsootrIndent') | finish | endif

" The line without its texts, characters and comment, whose brackets don't count.
function! s:code(line) abort
  let l:s = substitute(a:line, '"\%(\\.\|[^"\\]\)*"', '""', 'g')
  let l:s = substitute(l:s, "'\\%(\\\\.\\|[^'\\\\]\\)'", "''", 'g')
  return substitute(l:s, '//.*$', '', '')
endfunction

" Whether the line goes on with the expression of the one before: `.map(…)`, `&& …`, `?? …`.
function! s:goes_on(line) abort
  return a:line =~# '^\s*\%(\.\l\|?\.\|&&\|||\|??\|[-+*/%|]\s\)'
endfunction

function! TsootrIndent() abort
  " The line with the innermost bracket that is still open.
  let l:closed = 0
  let l:n = v:lnum - 1
  while l:n > 0
    for l:c in reverse(split(substitute(s:code(getline(l:n)), '[^][(){}]', '', 'g'), '\zs'))
      if l:c =~# '[])}]'
        let l:closed += 1
      elseif l:closed > 0
        let l:closed -= 1
      else
        let l:indent = indent(l:n)
        if getline(v:lnum) =~# '^\s*[])}]' | return l:indent | endif
        return l:indent + shiftwidth() * (s:goes_on(getline(v:lnum)) ? 2 : 1)
      endif
    endfor
    let l:n -= 1
  endwhile
  return s:goes_on(getline(v:lnum)) ? shiftwidth() : 0
endfunction
