local configs = require("nvchad.configs.lspconfig")

local servers = { "html", "cssls", "clangd", "neocmake", "lua_ls", "asm_lsp", "bashls", "rust_analyzer", "vtsls", "ruff", "zls"}

for _, lsp in ipairs(servers) do
  local opts = {
    on_attach = configs.on_attach,
    on_init = configs.on_init,
    capabilities = configs.capabilities,
  }

  if lsp == "clangd" then
    opts.filetypes = {
      "c",
      "cpp",
      "cuda",
    }
    opts.cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      "--completion-style=detailed",
    }

    opts.root_markers = {
      ".clangd",
      ".clang-tidy",
      ".clang-format",
      "compile_commands.json",
      "compile_flags.txt",
      ".git"
    }

    opts.init_options = {
      fallbackFlags = {
        -- "-std=c++20",
        "-Iinclude",
      },
    }
  end

  -- Configure server using native Neovim 0.11+ API (fixes the deprecation warning)
  vim.lsp.config(lsp, opts)
end

-- Enable all configured servers
vim.lsp.enable(servers)

-- Disable default virtual text to avoid duplication with error-lens
vim.diagnostic.config({
  virtual_text = false
})
