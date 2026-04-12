local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "autopep8" },
    formatters = {
      autopep8 = {
        prepend_args = { "--indent-size=2", "--max-line-length=120" },
    },
    },
    format_on_save = {
      timeout_ms = 500,
      lsp_fallback = true,
    },
    -- css = { "prettier" },
    -- html = { "prettier" },
  },

  -- format_on_save = {
  --   -- These options will be passed to conform.format()
  --   timeout_ms = 500,
  --   lsp_fallback = true,
  -- },
}

return options
