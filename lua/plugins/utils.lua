-- Terminal-only utilities. Anything that also works under VSCode
-- (flash, accelerated-jk, autopairs, lastplace, mini.*) lives in `lua/common/plugins/`.
return {
	-- toggleterm.nvim removed: NvChad's terminal covers it
	-- (<A-i> float, <A-h> horizontal, <A-v> vertical, <leader>pt pick).
	{
		"folke/persistence.nvim",
		-- Auto-restores the project's session on `nvim` / `nvim .` (lua/configs/session.lua).
		config = function()
			require("configs.session").setup()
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
	-- which-key.nvim: NvChad ships it (loads on <leader>, g, c, v, ...).
	-- 以下有需要開啟多 window split 再用
	{
		"s1n7ax/nvim-window-picker",
		config = function()
			-- <C-w>p: every other window gets a letter, press it to jump there --
			-- editors, nvim-tree, Source Control / Run and Debug, terminals alike.
			-- With just one other window it jumps straight there (autoselect_one).
			-- The plugin's defaults hide nvim-tree and terminals; empty lists keep them.
			require("window-picker").setup({
				filter_rules = {
					include_current_win = false,
					autoselect_one = true,
					bo = {
						filetype = { "notify", "fidget" },
						buftype = {},
					}
				}
			})
			vim.keymap.set("n",
				"<c-w>p",
				function()
					local window_number = require('window-picker').pick_window()
					if window_number then vim.api.nvim_set_current_win(window_number) end
				end,
				{ desc = "window pick (jump by letter)" }
			)
		end
	},
}
