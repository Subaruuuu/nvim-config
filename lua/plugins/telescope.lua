return {
	'nvim-telescope/telescope.nvim',
	-- NvChad's spec only loads telescope on `:Telescope`; your keymaps below live
	-- in `config`, so load it eagerly enough for them to exist from the start.
	event = "VeryLazy",
	dependencies = {
		'nvim-lua/plenary.nvim',
		{
			'nvim-telescope/telescope-fzf-native.nvim',
			build = 'make',
		},
	},
	-- `opts` already holds NvChad's telescope config (layout, icons, base46
	-- highlights); yours is merged on top.
	config = function (_, opts)
		opts = vim.tbl_deep_extend("force", opts or {}, {
			extensions = {
				fzf = {
					fuzzy = true, -- false will only do exact matching
					override_generic_sorter = true, -- override the generic sorter
					override_file_sorter = true, -- override the file sorter
					case_mode = 'smart_case', -- or "ignore_case" or "respect_case", the default case_mode is "smart_case"
				}
			}
		})

		local telescope = require('telescope')
		telescope.setup(opts)

		telescope.load_extension('fzf')
		-- NvChad's own pickers: `themes` (<leader>th) and `terms` (<leader>pt)
		for _, ext in ipairs(opts.extensions_list or {}) do
			pcall(telescope.load_extension, ext)
		end

		local builtin = require('telescope.builtin')

		vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = 'find files' })
		vim.keymap.set('n', '<leader>fg', builtin.live_grep, { desc = 'live grep' })
		vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = 'buffers' })
		vim.keymap.set('n', '<leader>fh', builtin.help_tags, { desc = 'help tags' })
		vim.keymap.set('n', '<leader>?', builtin.oldfiles, { desc = '[?] Find recently opened files' })
		-- `<leader>/` (fuzzy find in current buffer) is NvChad's toggle-comment now.
		-- NvChad's `<leader>fz` does the same fuzzy find.
	end
}
