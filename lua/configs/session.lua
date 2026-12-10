-- Per-project sessions on top of folke/persistence.nvim, VSCode style:
-- reopening a project brings back its buffers, splits, cursor positions and
-- the sidebar that was showing (nvim-tree / Source Control / Run and Debug).
--
--   nvim  or  nvim .      -> restore this directory's session (if there is one)
--   nvim some/file        -> no restore, just open the file
--   <leader>qs / ql / qd  -> restore this dir / restore last / don't save on exit
--
-- Sessions live in stdpath("state")/sessions/, one per directory (and git branch).
local M = {}

local api = vim.api

-- What a session file may contain. "terminal" and "blank" are left out:
-- terminals come back as dead buffers and sidebars as empty windows.
-- "globals" carries vim.g.IdeSidebar (uppercase globals are saved).
local sessionoptions = { "buffers", "curdir", "folds", "help", "tabpages", "winsize", "globals" }

--- Windows a session can't restore: sidebars, diff tabs, terminals.
local function close_unrestorable()
	local view = require("ide.view")
	vim.g.IdeSidebar = view.active_sidebar() or ""
	view.close_all()

	-- diff tabs opened from Source Control
	for _, tab in ipairs(api.nvim_list_tabpages()) do
		if api.nvim_tabpage_is_valid(tab) and vim.t[tab].ide_diff then
			api.nvim_set_current_tabpage(tab)
			pcall(require("ide.scm.diff").close)
		end
	end

	-- terminals (NvChad's <A-h>/<A-v>/<A-i>, <C-`> panel, :terminal)
	for _, w in ipairs(api.nvim_list_wins()) do
		if api.nvim_win_is_valid(w) and vim.bo[api.nvim_win_get_buf(w)].buftype == "terminal" then
			if #api.nvim_tabpage_list_wins(api.nvim_win_get_tabpage(w)) > 1 then
				pcall(api.nvim_win_close, w, true)
			end
		end
	end
end

local function restore_sidebar()
	local which = vim.g.IdeSidebar
	vim.g.IdeSidebar = nil
	if not which or which == "" then
		return
	end
	local editor = api.nvim_get_current_win()
	if which == "tree" then
		pcall(function()
			require("nvim-tree.api").tree.open()
		end)
	elseif which == "scm" then
		pcall(vim.cmd, "IdeScm")
	elseif which == "debug" then
		pcall(vim.cmd, "IdeDebug")
	end
	-- keep the cursor in the editor, not in the sidebar
	if api.nvim_win_is_valid(editor) then
		api.nvim_set_current_win(editor)
	end
end

--- The directory to restore for, or nil when nvim was started on files/stdin.
local function startup_dir()
	if vim.g.ide_started_with_stdin then
		return nil
	end
	local argc = vim.fn.argc(-1)
	if argc == 0 then
		return vim.fn.getcwd()
	end
	if argc == 1 then
		local arg = vim.fn.argv(0, -1)
		if vim.fn.isdirectory(arg) == 1 then
			return vim.fn.fnamemodify(arg, ":p")
		end
	end
end

function M.setup()
	local persistence = require("persistence")
	persistence.setup()
	vim.opt.sessionoptions = sessionoptions

	local map = vim.keymap.set
	map("n", "<leader>qs", function() persistence.load() end, { desc = "session restore (this dir)" })
	map("n", "<leader>ql", function() persistence.load({ last = true }) end, { desc = "session restore last" })
	map("n", "<leader>qd", function() persistence.stop() end, { desc = "session don't save on exit" })

	local group = api.nvim_create_augroup("ide_session", { clear = true })

	api.nvim_create_autocmd("StdinReadPre", {
		group = group,
		callback = function()
			vim.g.ide_started_with_stdin = true
		end,
	})

	api.nvim_create_autocmd("User", {
		group = group,
		pattern = "PersistenceSavePre",
		callback = close_unrestorable,
	})

	api.nvim_create_autocmd("User", {
		group = group,
		pattern = "PersistenceLoadPost",
		callback = function()
			vim.schedule(restore_sidebar)
		end,
	})

	-- Auto-restore. `nested` so the restored buffers get their BufRead/FileType
	-- autocmds (filetype, treesitter, LSP, gitsigns).
	api.nvim_create_autocmd("VimEnter", {
		group = group,
		nested = true,
		callback = function()
			local dir = startup_dir()
			if not dir then
				return
			end
			if vim.fn.argc(-1) == 1 then
				-- `nvim .`: drop the directory buffer (and nvim-tree's hijack of it)
				vim.cmd.cd(vim.fn.fnameescape(dir))
				if vim.fn.filereadable(persistence.current()) == 0
					and vim.fn.filereadable(persistence.current({ branch = false })) == 0 then
					return -- no session yet: keep nvim-tree's directory view
				end
				vim.cmd("silent! %argdelete")
			end
			local dir_bufs = vim.tbl_filter(function(b)
				return vim.fn.isdirectory(api.nvim_buf_get_name(b)) == 1
			end, api.nvim_list_bufs())
			persistence.load()
			for _, b in ipairs(dir_bufs) do
				if api.nvim_buf_is_valid(b) then
					pcall(api.nvim_buf_delete, b, { force = true })
				end
			end
		end,
	})
end

return M
