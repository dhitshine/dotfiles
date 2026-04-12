require("hlchunk").setup({
  chunk = {
    enable = true,
    style = { { fg = "#f57d21" } }, -- warna bebas
  },
  indent = {
    enable = true,
    chars = { "│" }, -- garis indent
    style = { { fg = "#5c6370" } },
  },
  line_num = {
    enable = false, -- opsional
  },
  blank = {
    enable = false, -- opsional
  },
})
