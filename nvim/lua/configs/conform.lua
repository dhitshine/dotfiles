local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    -- python = { "ruff" }
    -- css = { "prettier" },
    -- html = { "prettier" },
  },

  formatters = {
    autopep8 = {
      prepend_args = { "--indent-size=2", "--max-line-length=120" },
    },
  },

  format_on_save = {
    -- These options will be passed to conform.format()
    timeout_ms = 500,
    lsp_format = "never",
  },
}

return options
