-- Terminal-only utilities. Anything that also works under VSCode
-- (flash, accelerated-jk, autopairs, lastplace, mini.*) lives in `lua/common/plugins/`.
return {
	{
		"akinsho/toggleterm.nvim",
		version = "*",
		opts = {
			-- direction = "horizontal",
			direction = "float",
			open_mapping = [[<C-\>]],
		},
	},
	{
		"folke/persistence.nvim",
		config = function()
			require("persistence").setup()
			vim.keymap.set("n","<leader>qs", [[<cmd>lua require("persistence").load()<cr>]])
			vim.keymap.set("n","<leader>ql", [[<cmd>lua require("persistence").load({ last = true})<cr>]])
			vim.keymap.set("n","<leader>qd", [[<cmd>lua require("persistence").stop()<cr>]])
		end
	},
	{
		"kamykn/spelunker.vim",
		event = "VeryLazy",
		config = function()
			vim.g.spelunker_check_type = 2
		end
	},
	{
		"ellisonleao/glow.nvim",
		event = "VeryLazy",
		config = true,
	},
	-- neo-tree.nvim -> replaced by NvChad's nvim-tree (<C-n> toggle, <leader>e focus).
	-- Its `<leader>l` (previous window) now lives in lua/mappings.lua.
	{
		"nvim-tree/nvim-tree.lua",
		-- Merged over NvChad's nvim-tree opts. Like VSCode's explorer, show
		-- git-ignored files (node_modules, dist, .env ...); NvChad's
		-- highlight_git dims them. `I` toggles them, `H` toggles dotfiles.
		opts = {
			filters = { git_ignored = false },
		},
	},
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = true,
	},
	-- 以下有需要開啟多 window split 再用
	{
		"s1n7ax/nvim-window-picker",
		config = function()
			require("window-picker").setup({
				filter_rules = {
					include_current_win = true,
					bo = {
						filetype = { "NvimTree", "ide_scm", "ide_debug" },
						buftype = { 'terminal' },
					}
				}
			})
			vim.keymap.set("n",
				"<c-w>p",
				function()
					local window_number = require('window-picker').pick_window()
					if window_number then vim.api.nvim_set_current_win(window_number) end
				end
			)
		end
	},
}
