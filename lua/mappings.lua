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

-- Leave insert mode with `jk` (same as the NvChad starter's mappings.lua).
-- Under VSCode, insert mode belongs to VSCode: use vscode-neovim's
-- "vscode-neovim.compositeKeys" setting there instead.
map("i", "jk", "<ESC>", { desc = "escape insert mode" })

-- ─── VSCode-like terminal panel ─────────────────────────────────────────────
-- One terminal at the bottom, full width (NvChad's term module, so it is kept
-- alive while hidden):
--   hidden                 -> open it and focus it
--   shown, not focused     -> focus it
--   shown and focused      -> hide it, back to the editor window you came from
-- Keys: Ctrl+` and Cmd+J like VSCode (need a terminal that reports them, see
-- README), plus <C-\> which every terminal sends.
-- Inside the terminal: <C-x> = normal mode (then <C-h/j/k/l>, <leader>... work).
local panel_term_id = "idePanelTerm"
local last_editor_win

local function panel_term_toggle()
	local api = vim.api
	local info
	for _, o in pairs(vim.g.nvchad_terms or {}) do
		if o.id == panel_term_id then
			info = o
		end
	end
	local win = (info and api.nvim_buf_is_valid(info.buf)) and vim.fn.bufwinid(info.buf) or -1
	local cur = api.nvim_get_current_win()

	if win ~= -1 and win ~= cur then -- shown, not focused
		last_editor_win = cur
		api.nvim_set_current_win(win)
		vim.cmd.startinsert()
		return
	end
	if win == -1 then -- hidden
		last_editor_win = cur
	end

	require("nvchad.term").toggle { pos = "bo sp", id = panel_term_id, size = 0.3 }

	if win ~= -1 then -- just hid it
		vim.cmd.stopinsert()
		if last_editor_win and api.nvim_win_is_valid(last_editor_win) then
			api.nvim_set_current_win(last_editor_win)
		end
	end
end

for _, lhs in ipairs { "<C-`>", "<D-j>", "<C-\\>" } do
	map({ "n", "i", "t" }, lhs, panel_term_toggle, { desc = "terminal toggle panel (VSCode)" })
end
-- Terminals without the kitty keyboard protocol send Ctrl+` as NUL (<C-@>),
-- the same byte as Ctrl+Space; not mapped in insert mode, where <C-Space> is
-- cmp's "complete".
map({ "n", "t" }, "<C-@>", panel_term_toggle, { desc = "terminal toggle panel (Ctrl+`)" })
