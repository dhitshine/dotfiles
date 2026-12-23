vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = " "
-- Neovim 0.13 deprecated vim.F.if_nil (renamed to vim.nonnil); plenary still calls it.
if vim.nonnil then vim.F.if_nil = vim.nonnil end
-------------------------------------------------
-- Bootstrap lazy.nvim
-------------------------------------------------
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

-------------------------------------------------
-- Load plugins
-------------------------------------------------
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },
  { import = "plugins" },
}, require "configs.lazy")

-------------------------------------------------
-- Load theme
-------------------------------------------------
dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

-------------------------------------------------
-- Load user config modules
-------------------------------------------------
require "options"
require "autocmds"

vim.schedule(function()
  require "mappings"
end)

require "arfy_statusline"
