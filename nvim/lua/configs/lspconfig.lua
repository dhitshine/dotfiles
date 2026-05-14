vim.lsp.config.pylsp = {
  settings = {
    pylsp = {
      plugins = {
        pycodestyle = {
          enabled = true,
          maxLineLength = 120,
          ignore = {'E501', 'W503'}
        },
        pyflakes = {
          enabled = true
        },
        pylint = {
          enabled = false
        }
      }
    }
  }
}
vim.lsp.config.clangd = {
  cmd = {
    "clangd",
    "--enable-config",
  },
}
-- Enable semua LSP servers
local servers = { "html", "cssls", "pylsp", "clangd", "neocmake", "lua_ls", "asm_lsp", "bashls", "rust_analyzer", "vtsls"}
vim.lsp.enable(servers)
