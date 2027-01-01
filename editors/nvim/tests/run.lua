-- Checks the plugin: nvim --headless --clean -l tests/run.lua [files to indent]
local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
vim.opt.runtimepath:prepend(root)
vim.cmd('filetype plugin indent on | syntax on | runtime! ftdetect/*.vim plugin/*.lua')
local failed = 0
local function check(what, got, wanted)
  if not vim.deep_equal(got, wanted) then
    failed = failed + 1
    print(('%s: %s instead of %s'):format(what, vim.inspect(got), vim.inspect(wanted)))
  end
end

require('tsootr').install()
local lines = {
  'import ~/base.{Id};',
  '@derive(Plain)',
  'export struct Point { x: Int, type: Str }',
  'fn area(shape: Shape) -> Float => match shape { .Circle(r) => r * 2.5, _ => 0.0 };',
  'val s = sql"select {shape.type:?} from t";',
}
local file = vim.fn.tempname() .. '.tsr'
vim.fn.writefile(lines, file)
vim.cmd.edit(file)
check('filetype', vim.bo.filetype, 'tsootr')
check('comments', vim.bo.commentstring, '// %s')
check('tree-sitter is on', vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil, true)
vim.treesitter.get_parser(0, 'tsootr'):parse(true)

-- The last colour of a word, as tree-sitter and as the syntax file give it.
local function colour(line, word, from)
  local column = assert(lines[line]:find(word, from or 1, true)) - 1
  local found = vim.tbl_filter(function(c) return c.lang == 'tsootr' end, vim.treesitter.get_captures_at_pos(0, line - 1, column))
  return found[#found] and found[#found].capture
end
check('@derive', colour(2, 'derive'), 'attribute')
check('struct', colour(3, 'struct'), 'keyword.type')
check('a field called type', colour(3, 'type'), 'property')
check('Int', colour(3, 'Int'), 'type.builtin')
check('fn', colour(4, 'fn'), 'keyword.function')
check('area', colour(4, 'area'), 'function')
check('shape', colour(4, 'shape'), 'variable.parameter')
check('.Circle', colour(4, 'Circle'), 'constant')
check('2.5', colour(4, '2.5'), 'number')
check('sql', colour(5, 'sql'), 'function.macro')
check('the format', colour(5, ':?'), 'string.special')

vim.treesitter.stop()
vim.bo.syntax = 'tsootr'
local function old(line, word)
  return vim.fn.synIDattr(vim.fn.synID(line, lines[line]:find(word, 1, true), 1), 'name')
end
check('syntax: struct', old(3, 'struct'), 'tsootrKeyword')
check('syntax: Shape', old(4, 'Shape'), 'tsootrType')
check('syntax: a value', old(5, 'shape'), 'tsootrValue')
check('syntax: a text', old(5, 'select'), 'tsootrString')

-- An error of the compiler leads to its place.
vim.cmd('compiler tsootr')
local errors = vim.fn.getqflist({ lines = { 'error[E0120]: `x` can\'t change', '  --> src/main.tsr:3:7', '   |', ' 3 |     x = 2;' }, efm = vim.o.errorformat }).items
errors = vim.tbl_filter(function(e) return e.valid == 1 end, errors)
check('one error', #errors, 1)
if errors[1] then
  check('its place', { errors[1].lnum, errors[1].col }, { 3, 7 })
end

-- A formatted file keeps its indentation.
for _, path in ipairs(arg) do
  vim.cmd.edit(path)
  local before = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  vim.cmd('silent normal! gg=G')
  local after = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  for i, line in ipairs(before) do
    if line ~= after[i] then
      print(('%s:%d is indented differently: %s'):format(path, i, line))
      failed = failed + 1
    end
  end
  vim.cmd('bwipeout!')
end
print(failed == 0 and 'ok' or failed .. ' failed')
os.exit(failed == 0 and 0 or 1)
