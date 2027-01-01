vim.api.nvim_create_user_command('TsootrInstall', function()
  require('tsootr').install()
end, { desc = 'Build the tree-sitter parser for Tsootr' })
