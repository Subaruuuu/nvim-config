-- VSCode-like bottom panel for debugging: ONE window at the bottom with tabs
--
--     DEBUG CONSOLE │ JAVASCRIPT DEBUG TERMINAL
--
-- The Debug Console is nvim-dap's REPL; the other tabs are the terminals
-- nvim-dap opens for a session (debug terminal, launch.json "console":
-- "integratedTerminal"). Click a tab, or <Tab> / <S-Tab> in normal mode.
-- Terminals that exited drop out of the tab list.
--
-- Also: stopping at a breakpoint opens the code in an editor window, never in
-- this panel (nvim-dap's default jumps into the previous window, which was
-- often the console).
local api = vim.api

local M = {}

M.height = 12

local CONSOLE = "console"

-- ─── tabs ───────────────────────────────────────────────────────────────────

local function repl_buf()
	for _, b in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_loaded(b) and vim.bo[b].filetype == "dap-repl" then
			return b
		end
	end
end

local function is_dap_terminal(b)
	return api.nvim_buf_is_valid(b)
		and vim.bo[b].buftype == "terminal"
		and api.nvim_buf_get_name(b):find("[dap-terminal]", 1, true) ~= nil
end

local function running(b)
	local job = vim.b[b].terminal_job_id
	return job ~= nil and vim.fn.jobwait({ job }, 0)[1] == -1
end

--- { key, label, buf? }[] in display order: console first, then live terminals.
function M.tabs()
	local tabs = { { key = CONSOLE, label = "DEBUG CONSOLE", buf = repl_buf() } }
	for _, b in ipairs(api.nvim_list_bufs()) do
		if is_dap_terminal(b) and running(b) then
			local name = api.nvim_buf_get_name(b):match("%[dap%-terminal%]%s*(.*)$") or "TERMINAL"
			tabs[#tabs + 1] = { key = b, label = name:upper(), buf = b }
		end
	end
	return tabs
end

-- ─── window ─────────────────────────────────────────────────────────────────

function M.win()
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if vim.w[w].ide_bottom then
			return w
		end
	end
end

local function render_winbar(w)
	if not (w and api.nvim_win_is_valid(w)) then
		return
	end
	local cur = api.nvim_win_get_buf(w)
	local parts = {}
	for i, t in ipairs(M.tabs()) do
		local active = t.buf == cur
		parts[#parts + 1] = ("%%%d@v:lua.require'ide.debug.bottom'.click@%s %s %%X"):format(
			i,
			active and "%#IdeBottomTabActive#" or "%#IdeBottomTab#",
			t.label
		)
	end
	vim.wo[w].winbar = " " .. table.concat(parts, "%#IdeBottomTab#│") .. "%#IdeBottomTab#%=<Tab> switch  "
end

function M.refresh()
	render_winbar(M.win())
end

local function ensure_win()
	local w = M.win()
	if w then
		return w
	end
	local cur = api.nvim_get_current_win()
	vim.cmd("botright " .. M.height .. "split")
	w = api.nvim_get_current_win()
	vim.w[w].ide_bottom = true
	api.nvim_set_current_win(cur)
	return w
end

local function style(w)
	local o = vim.wo[w][0]
	o.number = false
	o.relativenumber = false
	o.signcolumn = "no"
	o.foldcolumn = "0"
	o.cursorline = false
	o.spell = false
	vim.wo[w].winfixheight = true
end

local function bottom_keys(b)
	if vim.b[b].ide_bottom_keys then
		return
	end
	vim.b[b].ide_bottom_keys = true
	vim.keymap.set("n", "<Tab>", function()
		M.cycle(1)
	end, { buffer = b, desc = "next panel tab" })
	vim.keymap.set("n", "<S-Tab>", function()
		M.cycle(-1)
	end, { buffer = b, desc = "previous panel tab" })
end

--- Show a tab in the bottom panel.
---@param which "console"|integer  "console" or a terminal buffer
---@param opts? { focus?: boolean }
function M.show(which, opts)
	opts = opts or {}
	local prev = api.nvim_get_current_win()
	local w = ensure_win()
	local b
	if which == CONSOLE then
		b = repl_buf()
		if not b then
			-- let nvim-dap create its REPL buffer *in our window* (and remember it,
			-- so its own repl.open() reuses this window too)
			local nr = api.nvim_win_get_number(w)
			pcall(require("dap.repl").open, {}, nr .. "wincmd w")
			b = repl_buf()
		end
	else
		b = which
	end
	if not (b and api.nvim_buf_is_valid(b)) then
		return
	end
	if api.nvim_win_get_buf(w) ~= b then
		api.nvim_win_set_buf(w, b)
	end
	style(w)
	bottom_keys(b)
	render_winbar(w)
	if opts.focus then
		api.nvim_set_current_win(w)
	elseif api.nvim_win_is_valid(prev) then
		api.nvim_set_current_win(prev)
	end
	return w
end

--- Open the panel if it is closed (console tab); keep the current tab otherwise.
function M.ensure()
	if M.win() then
		return M.refresh()
	end
	M.show(CONSOLE)
end

function M.cycle(delta)
	local w = M.win()
	if not w then
		return
	end
	local tabs = M.tabs()
	local cur = api.nvim_win_get_buf(w)
	local idx = 1
	for i, t in ipairs(tabs) do
		if t.buf == cur then
			idx = i
		end
	end
	local nxt = tabs[(idx - 1 + delta) % #tabs + 1]
	local focused = api.nvim_get_current_win() == w
	M.show(nxt.key, { focus = focused })
	if focused then
		start_typing(w)
	end
end

--- Focused tab: type right away (shell prompt / console input line).
local function start_typing(w)
	if api.nvim_get_current_win() ~= w then
		return
	end
	local b = api.nvim_win_get_buf(w)
	if vim.bo[b].filetype == "dap-repl" then
		vim.cmd("startinsert!") -- end of the "dap> " input line
	else
		vim.cmd.startinsert()
	end
end

function M.click(i)
	local t = M.tabs()[i]
	if t then
		start_typing(M.show(t.key, { focus = true }))
	end
end

function M.close()
	local w = M.win()
	if w and #api.nvim_tabpage_list_wins(0) > 1 then
		api.nvim_win_close(w, true)
	end
end

-- ─── where code opens when the debugger stops ──────────────────────────────

local function is_editor_win(w)
	if not api.nvim_win_is_valid(w) or api.nvim_win_get_config(w).relative ~= "" then
		return false
	end
	if vim.w[w].ide_bottom or vim.w[w].ide_panel then
		return false
	end
	local b = api.nvim_win_get_buf(w)
	return vim.bo[b].buftype == "" or vim.b[b].dap_source_buf == true
end

--- nvim-dap `switchbuf`: show the frame in an editor window and focus it.
function M.switchbuf(bufnr, line, column)
	local target
	-- 1. an editor window already showing the buffer
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if is_editor_win(w) and api.nvim_win_get_buf(w) == bufnr then
			target = w
			break
		end
	end
	-- 2. the current window, or the last used one, if it is an editor window
	if not target then
		local cur = api.nvim_get_current_win()
		local last = vim.fn.win_getid(vim.fn.winnr("#"))
		target = (is_editor_win(cur) and cur) or (is_editor_win(last) and last) or nil
	end
	-- 3. any editor window, largest first
	if not target then
		local best = 0
		for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
			local size = api.nvim_win_get_width(w) * api.nvim_win_get_height(w)
			if is_editor_win(w) and size > best then
				target, best = w, size
			end
		end
	end
	-- 4. none left (only panels): split one off above the bottom panel
	if not target then
		local bw = M.win()
		if bw then
			api.nvim_set_current_win(bw)
		end
		vim.cmd("aboveleft split")
		target = api.nvim_get_current_win()
		vim.w[target].ide_bottom = nil
	end

	if api.nvim_win_get_buf(target) ~= bufnr then
		api.nvim_win_set_buf(target, bufnr)
	end
	api.nvim_set_current_win(target)
	pcall(api.nvim_win_set_cursor, target, { line, math.max((column or 1) - 1, 0) })
	api.nvim_win_call(target, function()
		if line < vim.fn.line("w0") or line > vim.fn.line("w$") then
			vim.cmd("normal! zz")
		end
		vim.cmd("normal! zv")
	end)
end

-- ─── setup ──────────────────────────────────────────────────────────────────

function M.setup(opts)
	M.height = (opts and opts.height) or M.height
	api.nvim_set_hl(0, "IdeBottomTabActive", { link = "IdeTitle", default = true })
	api.nvim_set_hl(0, "IdeBottomTab", { link = "IdeMuted", default = true })

	local dap = require("dap")
	dap.defaults.fallback.switchbuf = M.switchbuf
	-- session terminals: created hidden, then shown as a tab (TermOpen below)
	dap.defaults.fallback.terminal_win_cmd = function()
		return api.nvim_create_buf(false, false)
	end

	local group = api.nvim_create_augroup("ide_debug_bottom", { clear = true })
	api.nvim_create_autocmd("TermOpen", {
		group = group,
		callback = function(args)
			-- nvim-dap names the buffer right after starting the job
			vim.schedule(function()
				if is_dap_terminal(args.buf) then
					M.show(args.buf)
				end
			end)
		end,
	})
	api.nvim_create_autocmd("TermClose", {
		group = group,
		callback = function(args)
			vim.schedule(function()
				if not is_dap_terminal(args.buf) then
					return
				end
				-- like VSCode: an exited debug terminal goes away -> back to the console
				local w = M.win()
				if w and api.nvim_win_get_buf(w) == args.buf then
					M.show(CONSOLE, { focus = api.nvim_get_current_win() == w })
				else
					M.refresh()
				end
			end)
		end,
	})
end

return M
