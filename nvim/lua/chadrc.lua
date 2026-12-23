-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua

---@type ChadrcConfig
local M = {}

M.base46 = {
  theme = "everblush",
  transparency = false,
  hl_override = {
    Normal = { bg = "#101319" },
    NormalNC = { bg = "#101319" },
    NormalFloat = { bg = "#101319" },
    FloatBorder = { bg = "#101319", fg = "#101319" },
    SignColumn = { bg = "#101319" },
    EndOfBuffer = { bg = "#101319" },
    FoldColumn = { bg = "#101319" },
    CursorLine = { bg = "#1b202a" },
    NvimTreeNormal = { bg = "#0f1517" },
    NvimTreeNormalNC = { bg = "#0f1517" },
    NvimTreeEndOfBuffer = { bg = "#0f1517", fg = "#0f1517" },
    NvimTreeWinSeparator = { fg = "#0f1517", bg = "#0f1517" },
    NvimTreeVertSplit = { fg = "#0f1517", bg = "#0f1517" },
    NvimTreeCursorLine = { bg = "#141b1e" },
    TelescopeNormal = { bg = "#101319" },
    TelescopeBorder = { bg = "#101319", fg = "#101319" },
    TelescopePromptNormal = { bg = "#101319" },
    TelescopePromptBorder = { bg = "#101319", fg = "#101319" },
    TelescopeResultsNormal = { bg = "#101319" },
    TelescopeResultsBorder = { bg = "#101319", fg = "#101319" },
    TelescopePreviewNormal = { bg = "#101319" },
    TelescopePreviewBorder = { bg = "#101319", fg = "#101319" },
    TelescopeTitle = { bg = "#101319", fg = "#cdd6f4" },
    Pmenu = { bg = "#101319" },
    PmenuSbar = { bg = "#101319" },
    PmenuThumb = { bg = "#232a35" },
    StatusLine = { bg = "#101319" },
    StatusLineNC = { bg = "#101319" },
  },
}

M.ui = {
  statusline = {
    theme = "minimal",
    separator_style = "round",
  },
  tabufline = {
    enabled = true,
    show_numbers = true,
  },
}

M.nvdash = {
  load_on_startup = true,
}

return M
