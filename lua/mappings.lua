-- Terminal-only keymaps that sit on top of NvChad's (`nvchad.mappings` runs right
-- before this file). Shared keymaps stay in `lua/settings/`.
local map = vim.keymap.set

-- was part of the neo-tree spec
map("n", "<leader>l", "<C-w>p", { desc = "Go to previous window" })
