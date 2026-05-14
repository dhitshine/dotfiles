return {
  -------------------------------------------------
  -- Formatting
  -------------------------------------------------
  {
    "stevearc/conform.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "ConformInfo" },
    opts = require "configs.conform",
  },

  -------------------------------------------------
  -- LSP
  -------------------------------------------------
  {
    "neovim/nvim-lspconfig",
    config = function()
      require("nvchad.configs.lspconfig").defaults()
      require "configs.lspconfig"
    end,
  },

  -------------------------------------------------
  -- UI Enhancements
  -------------------------------------------------
  {
    "shellRaining/hlchunk.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require "configs.chunk"
    end,
  },

  {
    "xiyaowong/transparent.nvim",
    event = "VeryLazy",
    config = function()
      require "configs.transparent"
    end,
  },

  { "nvzone/volt", lazy = true },
  { "nvzone/menu", lazy = true },
  { "rafamadriz/friendly-snippets", lazy = true },

  -------------------------------------------------
  -- Discord Presence
  -------------------------------------------------
  {
    "andweeb/presence.nvim",
    lazy = false,
    priority = 100,
    config = function()
      require "configs.presence"
    end,
  },

  -------------------------------------------------
  -- Diagnostics
  -------------------------------------------------
  {
    "chikko80/error-lens.nvim",
    lazy = true,
    event = "BufRead",
    dependencies = { "nvim-telescope/telescope.nvim" },
    opts = {
      enabled = true,
      auto_adjust = {
        enable = false,
        fallback_bg_color = nil,
        step = 7,
        total = 30,
      },
      prefix = 4,
      colors = {
        error_fg = "#FF6363",
        error_bg = "#4B252C",
        warn_fg = "#FA973A",
        warn_bg = "#403733",
        info_fg = "#5B38E8",
        info_bg = "#281478",
        hint_fg = "#25E64B",
        hint_bg = "#147828",
      },
    },
  },

  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "VeryLazy",
    enabled = false,
    priority = 1000,
    config = function()
      require "configs.inline"
    end,
  },

  -------------------------------------------------
  -- Auto-save
  -------------------------------------------------
  {
    "Pocco81/auto-save.nvim",
    lazy = true,
    config = function()
      require "configs.autosave"
    end,
  },

  -------------------------------------------------
  -- Telescope
  -------------------------------------------------
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    cmd = "Telescope",
    opts = function()
      return require "configs.telescope"
    end,
    config = function(_, opts)
      require("telescope").setup(opts)
    end,
  },

  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    build = ':TSUpdate',
    lazy = false,
  },
}
