return {
	{
		"mason-org/mason-lspconfig.nvim",
		cmd = { "Mason" },
		-- Same trigger as NvChad's own nvim-lspconfig spec. Loading this plugin chain
		-- (mason, lspconfig, lazydev, ...) from inside BufReadPost aborted the rest of
		-- that event in the TUI, so the first file opened after startup got no
		-- filetype (no highlighting, empty 'commentstring'). FilePost fires once the
		-- file has been read; LSP still attaches to it (vim.lsp.enable re-runs FileType).
		event = "User FilePost",
		dependencies = {
			"mason-org/mason.nvim",
			"neovim/nvim-lspconfig",
			"folke/lazydev.nvim",
			"hrsh7th/cmp-nvim-lsp",
		},
		config = function()
			-- mason.setup() is done by NvChad's mason spec (with its UI opts).

			-- mason-lspcofig 2025/05/06 breaking change deprecated "handlers" and "setup_handlers"
			-- use native "vim.lsp.config()" API or "automatic_enable" instead
			require("mason-lspconfig").setup({
				ensure_installed = {
					"lua_ls",
					"gopls",
					"pyright",
					"jsonls",
					"eslint",
					"html",
					"cssls",
					"marksman",
					"dockerls",
					"docker_compose_language_service",
					"bashls",
					-- "ts_ls",
				},
				automatic_enable = true,
			})

			-- Global LSP keymaps via LspAttach
			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(args)
					local bufnr = args.buf
					local function opts(desc)
						return { buffer = bufnr, desc = "LSP: " .. desc }
					end

					local map = vim.keymap.set
					-- map("n", "gd", vim.lsp.buf.definition, opts "Go to definition")
					-- map("n", "gi", vim.lsp.buf.implementation, opts "Go to implementation")
					-- Same keys as NvChad (gd / gD / <leader>D), but one distinct result jumps
					-- and several open a telescope picker instead of the bottom quickfix
					-- "LSP locations" window (lua/configs/lsp.lua). <leader>ra = rename (NvChad).
					local lsp_goto = require("configs.lsp")
					map("n", "gd", lsp_goto.definition, opts "Go to definition")
					map("n", "gD", lsp_goto.declaration, opts "Go to declaration")
					map("n", "<leader>D", lsp_goto.type_definition, opts "Go to type definition")
					map("n", "gi", require "telescope.builtin".lsp_implementations, opts "Go to implementation")
					map("n", "gr", require "telescope.builtin".lsp_references, opts "Go to references")
					-- K (hover) is a Neovim default since 0.10.
					map("n", "<leader>da", require "telescope.builtin".diagnostics, opts "Diagnostics")
					-- <leader>rn is NvChad's "toggle relative number"; rename is <leader>ra.
					map("n", "<leader>ca", vim.lsp.buf.code_action, opts "Code action")
					map("n", "<leader>cf", function()
						vim.lsp.buf.format { async = true }
					end, opts "Format")
				end,
			})

			-- Diagnostic visuals
			vim.diagnostic.config({
				virtual_text = true,
				signs = {
					text = {
						[vim.diagnostic.severity.ERROR] = "✘",
						[vim.diagnostic.severity.WARN] = "▲",
						[vim.diagnostic.severity.HINT] = "⚑",
						[vim.diagnostic.severity.INFO] = "",
					},
				},
				underline = true,
				update_in_insert = false,
				severity_sort = true,
			})

			local capabilities = vim.tbl_deep_extend("force",
				vim.lsp.protocol.make_client_capabilities(),
				require("cmp_nvim_lsp").default_capabilities()
			)

			-- `*` is the wildcard config every server inherits from.
			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			vim.lsp.config("ts_ls", {
				init_options = {
					preferences = {
						disableSuggestions = true,
					},
				},
				on_init = function(client)
					if client:supports_method("textDocument/semanticTokens") then
						client.server_capabilities.semanticTokensProvider = nil
					end
				end,
			})

			vim.lsp.enable("ts_ls")
		end
	},
	{
		-- Replaces the archived folke/neodev.nvim: teaches lua_ls about the Neovim
		-- API and about plugins in this config. Configures itself, no setup call
		-- in the LSP config above.
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
	},
}
