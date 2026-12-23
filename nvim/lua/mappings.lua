require "nvchad.mappings"

local map = vim.keymap.set

-------------------------------------------------
-- General
-------------------------------------------------
map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")
map("n", "<leader>n", ":ASToggle<CR>", { desc = "Toggle auto-save" })

-------------------------------------------------
-- Telescope
-------------------------------------------------
local builtin = require("telescope.builtin")
map("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
map("n", "<leader>fg", builtin.live_grep, { desc = "Live grep" })
map("n", "<leader>fb", builtin.buffers, { desc = "Buffers" })
map("n", "<leader>fh", builtin.help_tags, { desc = "Help tags" })
map("n", "<C-f>", "<cmd>Telescope current_buffer_fuzzy_find<CR>", { desc = "Search in buffer" })
map("n", "<A-f>", "<cmd>Telescope find_files<CR>", { desc = "Search file" })

-------------------------------------------------
-- Clipboard
-------------------------------------------------
map("v", "<C-c>", '"+y', { desc = "Copy to clipboard" })
map("n", "<C-v>", '"+p', { desc = "Paste from clipboard" })
map("i", "<C-v>", "<C-r>+", { desc = "Paste from clipboard" })
map("v", "<", "<gv")
map("v", ">", ">gv")
