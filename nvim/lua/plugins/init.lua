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
    lazy = false,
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
    -- enabled = false,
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
    config = function(_, opts)
      require("error-lens").setup(opts)

      local c = require("error-lens.config")
      local sev = vim.diagnostic.severity
      local groups = {
        [sev.ERROR] = { "ErrorLensErrorText", "ErrorLensErrorBg" },
        [sev.WARN]  = { "ErrorLensWarnText",  "ErrorLensWarnBg" },
        [sev.INFO]  = { "ErrorLensInfoText",  "ErrorLensInfoBg" },
        -- [sev.HINT]  = { "ErrorLensHintText",  "ErrorLensHintBg" },
      }

      for _, pair in pairs(groups) do
        for _, name in ipairs(pair) do
          local hl = vim.api.nvim_get_hl(c.namespace, { name = name })
          if hl and not vim.tbl_isempty(hl) then
            vim.api.nvim_set_hl(0, name, hl)
          end
        end
      end

      -- satu namespace extmark per namespace diagnostic,
      -- supaya rustc dan rust-analyzer tidak saling menghapus
      local function lens_ns(ns)
        return vim.api.nvim_create_namespace("error_lens_ns_" .. tostring(ns or 0))
      end

      local prefix_spacing = string.rep(" ", opts.prefix or 4)

      vim.diagnostic.handlers.error_lens = {
        show = function(namespace, bufnr, diagnostics, _)
          if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
            return
          end
          local ns = lens_ns(namespace)
          vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
          local seen = {}
          for _, d in ipairs(diagnostics) do
            local g = groups[d.severity]
            if g and d.lnum then
              local first = not seen[d.lnum]
              seen[d.lnum] = true
              local msg = d.message:gsub("%s*\n%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
              vim.api.nvim_buf_set_extmark(bufnr, ns, d.lnum, 0, {
                hl_mode = "combine",
                line_hl_group = g[1],
                hl_eol = true,
                hl_group = g[2],
                virt_text = {
                  { first and prefix_spacing or "" },
                  { "  " .. msg .. "  ", g[2] },
                },
                priority = (5 - d.severity) * 10,
                strict = false,
              })
            end
          end
        end,
        hide = function(namespace, bufnr)
          if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
            vim.api.nvim_buf_clear_namespace(bufnr, lens_ns(namespace), 0, -1)
          end
        end,
      }
    end,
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
