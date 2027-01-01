local M = {}

-- The folder of the plugin, editors/nvim, also if it is behind a link.
local root = vim.fn.fnamemodify(vim.uv.fs_realpath(debug.getinfo(1, 'S').source:sub(2)), ':p:h:h:h')

--- Builds the parser from editors/tree-sitter-tsootr with a C compiler: $CC, cc, gcc, clang or zig.
function M.install()
  local source = vim.fs.joinpath(vim.fs.dirname(root), 'tree-sitter-tsootr', 'src')
  local compiler
  for _, name in ipairs({ vim.env.CC or '', 'cc', 'gcc', 'clang', 'zig' }) do
    if name ~= '' and vim.fn.executable(name) == 1 then
      compiler = name
      break
    end
  end
  if not compiler then
    error('tsootr: the parser needs a C compiler, such as gcc or clang')
  end
  vim.fn.mkdir(root .. '/parser', 'p')
  -- The old file can be in use, so the new one is made beside it and then takes its place.
  local target = root .. '/parser/tsootr.so'
  local command = { compiler }
  if compiler:match('zig$') then table.insert(command, 'cc') end
  vim.list_extend(command, {
    '-shared', '-fPIC', '-O2', '-I', source, source .. '/parser.c', source .. '/scanner.c', '-o', target .. '.new',
  })
  local result = vim.system(command, { text = true }):wait()
  if result.code ~= 0 then
    error('tsootr: the parser could not be built:\n' .. (result.stderr or ''))
  end
  assert(vim.uv.fs_rename(target .. '.new', target))
  vim.notify('tsootr: the parser is built. Open the file again to use it.')
end

--- Turns on tree-sitter for this file, if the parser is there.
function M.start()
  if #vim.api.nvim_get_runtime_file('parser/tsootr.*', false) > 0 then
    pcall(vim.treesitter.start, 0, 'tsootr')
  end
end

return M
