require("nvchad.configs.lspconfig").defaults()

vim.lsp.config.pylsp = {
  cmd = { 'pylsp' },
  root_markers = { 'pyproject.toml', 'setup.py', 'setup.cfg', 'requirements.txt', 'Pipfile' },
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
local servers = { "html", "cssls", "pylsp", "clangd", "neocmake"}
vim.lsp.enable(servers)
-- read :h vim.lsp.config for changing options of lsp servers 
