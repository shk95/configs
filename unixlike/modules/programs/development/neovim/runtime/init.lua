vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.loader.enable()
if vim.fn.has("linux") == 1 and not (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY) then
  local osc52 = require("vim.ui.clipboard.osc52")
  local clipboard = { name = "OSC 52", copy = {}, paste = {} }
  for _, register in ipairs({ "+", "*" }) do
    clipboard.copy[register] = osc52.copy(register)
    clipboard.paste[register] = osc52.paste(register)
  end
  vim.g.clipboard = clipboard
end

require("configs_nvim.editing")
vim.o.foldexpr = "v:lua.require'configs_nvim.editing'.foldexpr()"

-- Load an existing user extension before setting up the packaged plugins.
local extension = vim.api.nvim_get_runtime_file("lua/craftzdog/plugins/local.lua", false)[1]
if extension then
  require("craftzdog.plugins.local")
end

require("configs_nvim.language")
require("configs_nvim.presentation")
