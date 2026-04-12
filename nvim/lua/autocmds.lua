require "nvchad.autocmds"

local autocmd = vim.api.nvim_create_autocmd

-------------------------------------------------
-- FileType-specific Indentation
-------------------------------------------------
autocmd("FileType", {
  pattern = { "cpp", "c" },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.expandtab = true
  end,
})

autocmd("FileType", {
  pattern = "python",
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.expandtab = true
  end,
})

-------------------------------------------------
-- LSP Diagnostic Configuration
-------------------------------------------------
autocmd("LspAttach", {
  callback = function()
    vim.diagnostic.config({
      virtual_text = false,
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = "󰅚",
          [vim.diagnostic.severity.WARN] = "󰀪",
          [vim.diagnostic.severity.HINT] = "󰌶",
          [vim.diagnostic.severity.INFO] = "",
        },
      },
      underline = true,
      update_in_insert = false,
      severity_sort = true,
    })
  end,
})

-------------------------------------------------
-- Custom Background Highlights
-------------------------------------------------
local bg_color = "#101319"

local function set_custom_highlights()
  local hl = vim.api.nvim_set_hl
  hl(0, "Normal", { bg = bg_color })
  hl(0, "NormalFloat", { bg = bg_color })
  hl(0, "NormalNC", { bg = bg_color })
  hl(0, "NvimTreeNormal", { bg = bg_color })
  hl(0, "NvimTreeNormalNC", { bg = bg_color })
  hl(0, "NvimTreeEndOfBuffer", { bg = bg_color, fg = bg_color })
  hl(0, "NvimTreeWinSeparator", { fg = bg_color, bg = bg_color })
  hl(0, "NvimTreeVertSplit", { fg = bg_color, bg = bg_color })
end

autocmd("VimEnter", {
  callback = function()
    vim.defer_fn(set_custom_highlights, 100)
  end,
})

autocmd("ColorScheme", {
  callback = set_custom_highlights,
})

autocmd({ "BufEnter", "FileType" }, {
  pattern = { "NvimTree", "*" },
  callback = function()
    vim.defer_fn(set_custom_highlights, 50)
  end,
})
