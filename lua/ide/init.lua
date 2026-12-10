-- IDE layer for terminal Neovim: VSCode-like Source Control and Run and Debug.
-- Never loaded under VSCode (see init.lua) -- VSCode has the real thing there.
--
--   lua/ide/view.lua          sidebar + rendering helpers
--   lua/ide/scm/              Source Control  (<leader>gg, :IdeScm)
--   lua/ide/debug/            Run and Debug   (<leader>dd, :IdeDebug, F5 …)
local M = {}

function M.setup()
	-- Sidebars borrow nvim-tree's highlight groups for a consistent look.
	if vim.g.base46_cache then
		pcall(dofile, vim.g.base46_cache .. "nvimtree")
	end

	require("ide.view").setup()
	require("ide.scm").setup()
	require("ide.breadcrumbs").setup() -- path > to > file.js above each file window

	-- The debugger part needs nvim-dap; it is wired up from lua/plugins/dap.lua
	-- once nvim-dap loads. The command works before that too.
	vim.api.nvim_create_user_command("IdeDebug", function()
		require("ide.debug").toggle()
	end, { desc = "Toggle the Run and Debug sidebar" })
end

return M
