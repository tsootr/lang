-- The plugin manager lazy.nvim runs this file after an installation or an update.
dofile(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h') .. '/lua/tsootr/init.lua').install()
