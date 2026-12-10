-- Keymaps shared by both hosts (terminal Neovim and VSCode + vscode-neovim).
-- Terminal-only keys: lua/mappings.lua. VSCode-only keys: lua/hosts/vscode.lua.

local map = vim.keymap.set

-- force to cancel arrows key
map({ "n", "i", "v" }, "<Left>", "<Nop>")
map({ "n", "i", "v" }, "<Right>", "<Nop>")
map({ "n", "i", "v" }, "<Up>", "<Nop>")
map({ "n", "i", "v" }, "<Down>", "<Nop>")

-- copy to the clipboard
map({ "v", "n" }, "<leader>y", "\"+y")

-- move up or down selected lines
map("v", "J", ":m '>+1<CR>gv=gv")
map("v", "K", ":m '<-2<CR>gv=gv")

-- indentation adjustment
map("v", "<Tab>", ">gv", { noremap = true, silent = true })
map("v", "<S-Tab>", "<gv", { noremap = true, silent = true })
