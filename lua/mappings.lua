require "nvchad.mappings"

-- add yours here
-- None of the keys below share an lhs with NvChad's mappings.lua; keys that did
-- clash were dropped in favour of NvChad's (see README).

-- Keymaps shared with VSCode (arrow keys off, <leader>y, visual J/K/<Tab>, ...).
require "common.mappings"

local map = vim.keymap.set

-- Buffer navigation. Close buffer is NvChad's <leader>x (`<leader>bc` would make
-- NvChad's <leader>b wait for timeoutlen).
map("n", "<S-h>", "<cmd>bprevious<cr>")
map("n", "<S-l>", "<cmd>bnext<cr>")

map("n", "<leader>l", "<C-w>p", { desc = "Go to previous window" })
