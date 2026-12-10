return {
	{
		"hrsh7th/nvim-cmp",
		-- CmdlineEnter: the `:` / `/` completion menu below must exist even before any file is opened.
		event = { "BufReadPost", "BufNewFile", "CmdlineEnter", "InsertEnter" },
		dependencies = {
			"hrsh7th/cmp-nvim-lsp",
			-- "hrsh7th/cmp-nvim-lua",
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-cmdline",
			"hrsh7th/cmp-path",
			"saadparwaiz1/cmp_luasnip",
			-- Debug Console completion (variables, functions, process.env...) from
			-- the running debugger, like VSCode's console input
			"rcarriga/cmp-dap",
			{
				"L3MON4D3/LuaSnip",
				dependencies = {
					"rafamadriz/friendly-snippets",
				},
			},
		},
		-- `opts` already holds NvChad's cmp config (menu style, icons, base46
		-- highlights); your sources/mappings are merged on top of it.
		config = function (_, opts)
			local has_words_before = function()
				local unpack = unpack or table.unpack
				local line, col = unpack(vim.api.nvim_win_get_cursor(0))
				return col ~= 0 and vim.api.nvim_buf_get_lines(0, line - 1, line, true)[1]:sub(col, col):match("%s") == nil
			end

			-- friendly-snippets are loaded by NvChad's LuaSnip config (nvchad.configs.luasnip).

			dofile(vim.fn.stdpath("config") .. "/lua/snippets/javascript.lua") -- load custom snippets

			local luasnip = require("luasnip")
			local cmp = require("cmp")

			local user = {
				sources = cmp.config.sources {
					{ name = "nvim_lsp" },
					{ name = "path" },
					{ name = "luasnip" },
					{ name = "buffer" },
					{ name = "nvim_lua" }, -- vim.* API completion; NvChad installs cmp-nvim-lua
				},
				mapping = cmp.mapping.preset.insert({
					["<Tab>"] = cmp.mapping(function(fallback)
						if cmp.visible() then
							cmp.select_next_item()
							-- You could replace the expand_or_jumpable() calls with expand_or_locally_jumpable()
							-- they way you will only jump inside the snippet region
						elseif luasnip.expand_or_jumpable() then
							luasnip.expand_or_jump()
						elseif has_words_before() then
							cmp.complete()
						else
							fallback()
						end
					end, { "i", "s" }),

					["<S-Tab>"] = cmp.mapping(function(fallback)
						if cmp.visible() then
							cmp.select_prev_item()
						elseif luasnip.jumpable(-1) then
							luasnip.jump(-1)
						else
							fallback()
						end
					end, { "i", "s" }),
					['<CR>'] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
				}),
				snippet = { -- configure how nvim-cmp interacts with snippet engine
					expand = function (args)
						luasnip.lsp_expand(args.body)
					end
				},
				experimental = {
					ghost_text = true,
				}
			}

			local merged = vim.tbl_deep_extend("force", opts or {}, user)
			-- Lists are merged index by index by tbl_deep_extend; keep your source list as-is.
			merged.sources = user.sources
			-- cmp is off in prompt buffers by default; the Debug Console is one
			merged.enabled = function()
				if vim.fn.reg_recording() ~= "" or vim.fn.reg_executing() ~= "" then
					return false
				end
				return vim.bo.buftype ~= "prompt" or require("cmp_dap").is_dap_buffer()
			end
			cmp.setup(merged)
			cmp.setup.filetype({ "dap-repl", "dapui_watches", "dapui_hover" }, {
				sources = { { name = "dap" } },
			})

			-- Command-line menu: besides <Tab>/<S-Tab> and <C-n>/<C-p> (preset), move with
			-- <Down>/<Up> and <C-j>/<C-k>. With the menu closed, <Down>/<Up> still walk
			-- the command history.
			local function cmdline_move(dir)
				return {
					c = function(fallback)
						if cmp.visible() then
							if dir > 0 then cmp.select_next_item() else cmp.select_prev_item() end
						else
							fallback()
						end
					end,
				}
			end
			local cmdline_mapping = cmp.mapping.preset.cmdline({
				["<Down>"] = cmdline_move(1),
				["<Up>"] = cmdline_move(-1),
				["<C-j>"] = cmdline_move(1),
				["<C-k>"] = cmdline_move(-1),
			})

			cmp.setup.cmdline('/', {
				mapping = cmdline_mapping,
				sources = {
					{ name = 'buffer' },
				}
			})

			cmp.setup.cmdline(':', {
				mapping = cmdline_mapping,
				sources = cmp.config.sources({
					{ name = 'path' },
					{
						name = 'cmdline',
						option = {
							ignore_cmds = { 'Man', '!' }
						}
					}
				})
			})
		end,
	}
}
