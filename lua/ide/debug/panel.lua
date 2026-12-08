-- "Run and Debug" sidebar, modelled on VSCode's debug view:
--
--   RUN AND DEBUG
--    ▶ Launch file           (F5)   <- selected configuration, click to start
--   ▾ VARIABLES
--     ▾ Local
--         count: 3                   <- yellow when the value changed since last stop
--       ▸ user: {name: 'a', …}
--   ▾ WATCH
--       items.length: 2
--   ▾ CALL STACK
--       main          PAUSED ON BREAKPOINT
--       ▶ handler   app.js:12
--   ▾ BREAKPOINTS
--       ☑ Uncaught Exceptions
--       ● app.js  src            12
--
-- Data comes straight from nvim-dap: the session's threads/frames/scopes, plus
-- our own `variables` / `evaluate` requests for expanded nodes and watches.
local api = vim.api
local view = require("ide.view")
local configs = require("ide.debug.configs")

local M = {}

local S = {
	collapsed = {}, ---@type table<string, boolean> sections
	expanded = {}, ---@type table<string, boolean> variable paths
	children = {}, ---@type table<integer, table[]> variablesReference -> variables
	pending = {}, ---@type table<integer, boolean>
	watch_results = {}, ---@type table<string, table>
	values_prev = {}, ---@type table<string, string>
	values_now = {}, ---@type table<string, string>
	stop_reason = {}, ---@type table<integer, string>
	exc_enabled = nil, ---@type table<string, boolean>? exception filter -> on
	watches = {}, ---@type string[]
	editor_buf = nil, ---@type integer? last code buffer, for picking configurations
	gen = 0, -- bumped on every stop/resume; responses from an older generation are dropped
}
M.state = S

-- ─── persistence of watch expressions (per working directory) ───────────────

local watch_file = vim.fn.stdpath("state") .. "/ide_watches.json"

local function load_watches()
	local ok, data = pcall(function()
		return vim.json.decode(table.concat(vim.fn.readfile(watch_file), "\n"))
	end)
	S.watches = ok and type(data) == "table" and data[vim.fn.getcwd()] or {}
end

local function save_watches()
	local ok, data = pcall(function()
		return vim.json.decode(table.concat(vim.fn.readfile(watch_file), "\n"))
	end)
	data = ok and type(data) == "table" and data or {}
	data[vim.fn.getcwd()] = S.watches
	pcall(vim.fn.writefile, { vim.json.encode(data) }, watch_file)
end

-- ─── session events (called from debug/init.lua) ────────────────────────────

--- New stop or resume: every variablesReference from before is now invalid.
function M.invalidate()
	S.gen = S.gen + 1
	S.children = {}
	S.pending = {}
	S.watch_results = {}
end

function M.on_stopped(body)
	if body and body.threadId then
		S.stop_reason[body.threadId] = body.reason
	end
	S.values_prev = S.values_now
	S.values_now = {}
	M.invalidate()
end

function M.on_session_start(session)
	S.stop_reason = {}
	S.values_prev, S.values_now = {}, {}
	M.invalidate()
	-- Re-apply the exception filters chosen in a previous session (VSCode remembers them).
	local filters = session and session.capabilities and session.capabilities.exceptionBreakpointFilters
	if filters and S.exc_enabled then
		local on = {}
		for _, f in ipairs(filters) do
			local v = S.exc_enabled[f.filter]
			if v == nil then
				v = f.default
			end
			if v then
				on[#on + 1] = f.filter
			end
		end
		pcall(session.set_exception_breakpoints, session, on)
	end
end

-- ─── helpers ────────────────────────────────────────────────────────────────

local function session()
	return require("dap").session()
end

local function fetch_children(ref)
	local s = session()
	if not s or S.pending[ref] or S.children[ref] then
		return
	end
	S.pending[ref] = true
	local gen = S.gen
	s:request("variables", { variablesReference = ref }, function(_, resp)
		if gen ~= S.gen then
			return
		end
		S.pending[ref] = nil
		S.children[ref] = resp and resp.variables or {}
		M.panel:schedule_render()
	end)
end

local function evaluate_watch(expr)
	local s = session()
	if not s or not s.current_frame or S.watch_results[expr] then
		return
	end
	S.watch_results[expr] = { loading = true }
	local gen = S.gen
	s:evaluate({ expression = expr, context = "watch" }, function(err, resp)
		if gen ~= S.gen then
			return
		end
		if err then
			S.watch_results[expr] = { err = err.message or "not available" }
		else
			S.watch_results[expr] = { result = resp.result, ref = resp.variablesReference or 0, type = resp.type }
		end
		M.panel:schedule_render()
	end)
end

local function value_hl(var)
	local t = (var.type or ""):lower()
	if t:match("number") or t:match("int") or t:match("float") then
		return "@number"
	elseif t:match("string") or t:match("str") then
		return "@string"
	elseif t:match("bool") then
		return "@boolean"
	end
	return nil
end

local function one_line(s)
	return (tostring(s or ""):gsub("\n", " "))
end

local function section(r, id, title, right)
	local collapsed = S.collapsed[id]
	r:line({ { collapsed and " ▸ " or " ▾ ", "IdeMuted" }, { title, "IdeSection" } }, { kind = "section", id = id }, right)
	return not collapsed
end

---@param parent_ref integer variablesReference of the container (for setVariable)
local function render_var(r, var, depth, path, parent_ref)
	local ref = var.variablesReference or 0
	local open = S.expanded[path]
	local indent = string.rep("  ", depth)
	local arrow = ref > 0 and (open and "▾ " or "▸ ") or "  "
	local value = one_line(var.value)
	S.values_now[path] = value
	local changed = S.values_prev[path] ~= nil and S.values_prev[path] ~= value
	r:line({
		{ "    " .. indent },
		{ arrow, "IdeMuted" },
		{ var.name, "@variable" },
		{ ": ", "IdeMuted" },
		{ value, changed and "IdeCurrent" or value_hl(var) },
	}, { kind = "var", path = path, ref = ref, var = var, parent_ref = parent_ref })
	if open and ref > 0 then
		local kids = S.children[ref]
		if not kids then
			fetch_children(ref)
			r:line({ { "    " .. indent .. "    …", "IdeMuted" } })
		else
			for _, c in ipairs(kids) do
				render_var(r, c, depth + 1, path .. "/" .. c.name, ref)
			end
		end
	end
end

-- ─── sections ───────────────────────────────────────────────────────────────

local function render_header(r, s)
	if s then
		local paused = s.stopped_thread_id ~= nil
		r:line({
			{ "  " },
			{ paused and " " or " ", paused and "IdeModified" or "IdeAdded" },
			{ (s.config and s.config.name) or "debug", "IdeTitle" },
			{ paused and "  paused" or "  running", "IdeMuted" },
		})
		return
	end
	local name = configs.selected or "Run and Debug"
	local btn = "  " .. name .. "  "
	r:line({ { "  " }, { btn, "IdeButton" }, { "  F5", "IdeMuted" } }, { kind = "start" })
end

local function render_configurations(r)
	if not section(r, "configs", "CONFIGURATIONS") then
		return
	end
	local list = configs.list(S.editor_buf)
	if #list == 0 then
		r:line({ { "     No configurations", "IdeMuted" } })
	end
	for _, i in ipairs(list) do
		local sel = i.config.name == configs.selected
		r:line(
			{ { sel and "   ● " or "     ", "IdeCurrent" }, { i.config.name, sel and "IdeTitle" or nil } },
			{ kind = "config", config = i.config },
			{ { i.source .. " ", "IdeMuted" } }
		)
	end
	r:line({ { "     ", nil }, { "⚙ launch.json", "IdeMuted" } }, { kind = "launchjson" })
end

local function render_variables(r, s)
	if not section(r, "variables", "VARIABLES") then
		return
	end
	local frame = s and s.stopped_thread_id and s.current_frame
	if not frame or not frame.scopes then
		return
	end
	for i, scope in ipairs(frame.scopes) do
		local key = "scope:" .. scope.name
		local open = S.expanded[key]
		if open == nil then
			open = i == 1 and not scope.expensive
		end
		r:line(
			{ { "   " }, { open and "▾ " or "▸ ", "IdeMuted" }, { scope.name, "IdeSection" } },
			{ kind = "scope", path = key, open = open }
		)
		if open then
			local vars = scope.variables
			if not vars and scope.variablesReference and scope.variablesReference > 0 then
				vars = S.children[scope.variablesReference]
				if not vars then
					fetch_children(scope.variablesReference)
				end
			end
			if not vars then
				r:line({ { "        …", "IdeMuted" } })
			else
				for _, v in ipairs(vars) do
					render_var(r, v, 0, scope.name .. "/" .. v.name, scope.variablesReference)
				end
			end
		end
	end
end

local function render_watch(r, s)
	if not section(r, "watch", "WATCH", { { " a: add ", "IdeMuted" } }) then
		return
	end
	local stopped = s and s.stopped_thread_id ~= nil
	for i, expr in ipairs(S.watches) do
		local res = stopped and S.watch_results[expr]
		if stopped and not res then
			evaluate_watch(expr)
		end
		local value, hl, ref = "not available", "IdeMuted", 0
		if res and res.result then
			value, hl, ref = one_line(res.result), value_hl(res), res.ref
		elseif res and res.err then
			value = one_line(res.err)
		elseif res and res.loading then
			value = "…"
		end
		local path = "watch:" .. expr
		local open = S.expanded[path]
		r:line({
			{ "    " },
			{ ref > 0 and (open and "▾ " or "▸ ") or "  ", "IdeMuted" },
			{ expr, "@variable" },
			{ ": ", "IdeMuted" },
			{ value, hl },
		}, { kind = "watch", index = i, path = path, ref = ref })
		if open and ref > 0 then
			local kids = S.children[ref]
			if not kids then
				fetch_children(ref)
			else
				for _, c in ipairs(kids) do
					render_var(r, c, 1, path .. "/" .. c.name, ref)
				end
			end
		end
	end
end

local function render_callstack(r, s)
	if not section(r, "callstack", "CALL STACK") then
		return
	end
	if not s or not s.threads then
		return
	end
	local ids = vim.tbl_keys(s.threads)
	table.sort(ids)
	for _, id in ipairs(ids) do
		local t = s.threads[id]
		local stopped = t.stopped or s.stopped_thread_id == id
		local reason = S.stop_reason[id]
		local status = stopped and ("PAUSED" .. (reason and (" ON " .. reason:upper()) or "")) or "RUNNING"
		r:line({ { "    " }, { t.name or ("Thread " .. id), "IdeSection" } }, { kind = "thread", thread = t }, {
			{ status .. " ", stopped and "IdeModified" or "IdeMuted" },
		})
		if stopped then
			for _, f in ipairs(t.frames or {}) do
				local cur = s.current_frame and s.current_frame.id == f.id
				local src = f.source and (f.source.name or vim.fn.fnamemodify(f.source.path or "", ":t")) or ""
				local subtle = f.presentationHint == "subtle" or f.presentationHint == "label"
					or (f.source and f.source.presentationHint == "deemphasize")
				r:line(
					{ { cur and "    ▶ " or "      ", "IdeCurrent" }, { f.name, subtle and "IdeMuted" or (cur and "IdeCurrent" or nil) } },
					{ kind = "frame", frame = f },
					{ { ("%s:%d "):format(src, f.line or 0), "IdeMuted" } }
				)
			end
		end
	end
end

local function render_breakpoints(r, s)
	if not section(r, "breakpoints", "BREAKPOINTS", { { " D: clear all ", "IdeMuted" } }) then
		return
	end
	local filters = s and s.capabilities and s.capabilities.exceptionBreakpointFilters
	for _, f in ipairs(filters or {}) do
		local on = S.exc_enabled and S.exc_enabled[f.filter]
		if on == nil then
			on = f.default or false
		end
		r:line({ { "     " }, { on and "☑ " or "☐ ", "IdeTitle" }, { f.label } }, { kind = "exception", filter = f, on = on })
	end
	local cwd = vim.fn.getcwd()
	local all = require("dap.breakpoints").get()
	local bufs = vim.tbl_keys(all)
	table.sort(bufs, function(a, b)
		return api.nvim_buf_get_name(a) < api.nvim_buf_get_name(b)
	end)
	for _, bufnr in ipairs(bufs) do
		local file = api.nvim_buf_get_name(bufnr)
		local name = vim.fn.fnamemodify(file, ":t")
		local dir = vim.fn.fnamemodify(file, ":h")
		if dir:sub(1, #cwd) == cwd then
			dir = dir:sub(#cwd + 2)
		end
		local list = all[bufnr]
		table.sort(list, function(a, b)
			return a.line < b.line
		end)
		for _, bp in ipairs(list) do
			local verified = not (bp.state and bp.state.verified == false)
			local icon = bp.logMessage and "◆ " or (bp.condition and "◐ " or "● ")
			r:line({
				{ "     " },
				{ icon, verified and "IdeDeleted" or "IdeMuted" },
				{ name },
				{ "  " .. dir, "IdeMuted" },
			}, { kind = "bp", buf = bufnr, line = bp.line, bp = bp }, { { tostring(bp.line) .. " ", "IdeMuted" } })
			local extra = bp.condition and ("if " .. bp.condition) or bp.logMessage and ("log: " .. bp.logMessage)
			if extra then
				r:line({ { "         " .. one_line(extra), "IdeMuted" } }, { kind = "bp", buf = bufnr, line = bp.line, bp = bp })
			end
		end
	end
end

local function render(_, r)
	local s = session()
	render_header(r, s)
	r:blank()
	if not s then
		render_configurations(r)
	end
	render_variables(r, s)
	render_watch(r, s)
	render_callstack(r, s)
	render_breakpoints(r, s)
	r:blank()
	r:line({ { "  ? keys", "IdeMuted" } })
end

-- ─── actions ────────────────────────────────────────────────────────────────

local function jump(bufnr, line)
	api.nvim_set_current_win(view.editor_win())
	api.nvim_set_current_buf(bufnr)
	pcall(api.nvim_win_set_cursor, 0, { line, 0 })
	vim.cmd("normal! zz")
end

function M.add_watch(expr)
	local function add(e)
		e = e and vim.trim(e) or ""
		if e == "" then
			return
		end
		table.insert(S.watches, e)
		save_watches()
		M.panel:render()
	end
	if expr then
		return add(expr)
	end
	vim.ui.input({ prompt = "Watch expression: " }, add)
end

local function remove_bp(item)
	local bps = require("dap.breakpoints")
	bps.remove(item.buf, item.line)
	local s = session()
	if s then
		s:set_breakpoints({ [item.buf] = bps.get(item.buf)[item.buf] or {} })
	end
end

local function set_exception(item)
	local s = session()
	if not s then
		return
	end
	S.exc_enabled = S.exc_enabled or {}
	S.exc_enabled[item.filter.filter] = not item.on
	local on = {}
	for _, f in ipairs(s.capabilities.exceptionBreakpointFilters or {}) do
		local v = S.exc_enabled[f.filter]
		if v == nil then
			v = f.default
		end
		if v then
			on[#on + 1] = f.filter
		end
	end
	s:set_exception_breakpoints(on)
end

function M.activate()
	local item = M.panel:item()
	if not item then
		return
	end
	local k = item.kind
	if k == "section" then
		S.collapsed[item.id] = not S.collapsed[item.id]
	elseif k == "scope" then
		S.expanded[item.path] = not item.open
	elseif (k == "var" or k == "watch") and item.ref > 0 then
		S.expanded[item.path] = not S.expanded[item.path]
	elseif k == "frame" then
		local s = session()
		if s then
			s:_frame_set(item.frame)
		end
	elseif k == "bp" then
		return jump(item.buf, item.line)
	elseif k == "exception" then
		set_exception(item)
	elseif k == "config" then
		return configs.run(item.config)
	elseif k == "start" then
		return configs.start(S.editor_buf)
	elseif k == "launchjson" then
		return configs.edit_launch_json()
	end
	M.panel:render()
end

function M.remove()
	local item = M.panel:item()
	if not item then
		return
	end
	if item.kind == "watch" then
		table.remove(S.watches, item.index)
		save_watches()
	elseif item.kind == "bp" then
		remove_bp(item)
	end
	M.panel:render()
end

function M.edit()
	local item = M.panel:item()
	if not item then
		return
	end
	if item.kind == "watch" then
		vim.ui.input({ prompt = "Watch expression: ", default = S.watches[item.index] }, function(e)
			if e and vim.trim(e) ~= "" then
				S.watches[item.index] = vim.trim(e)
				S.watch_results = {}
				save_watches()
				M.panel:render()
			end
		end)
	elseif item.kind == "bp" then
		vim.ui.input({ prompt = "Breakpoint condition: ", default = item.bp.condition or "" }, function(c)
			if c == nil then
				return
			end
			api.nvim_buf_call(item.buf, function()
				require("dap.breakpoints").set({ condition = c ~= "" and c or nil }, item.buf, item.line)
			end)
			local s = session()
			if s then
				local bps = require("dap.breakpoints")
				s:set_breakpoints({ [item.buf] = bps.get(item.buf)[item.buf] or {} })
			end
			M.panel:render()
		end)
	elseif item.kind == "var" then
		M.set_value(item)
	end
end

--- VSCode "Set Value"
function M.set_value(item)
	item = item or M.panel:item()
	local s = session()
	if not (s and item and item.kind == "var" and item.parent_ref) then
		return
	end
	if not s.capabilities.supportsSetVariable then
		return vim.notify("Adapter doesn't support setting variables", vim.log.levels.WARN)
	end
	vim.ui.input({ prompt = item.var.name .. " = ", default = item.var.value }, function(v)
		if not v then
			return
		end
		s:request("setVariable", { variablesReference = item.parent_ref, name = item.var.name, value = v }, function(err)
			if err then
				vim.notify(err.message or "setVariable failed", vim.log.levels.ERROR)
			end
			-- re-request the current frame so every view shows fresh values
			S.values_prev = S.values_now
			M.invalidate()
			if s.current_frame then
				s:_frame_set(s.current_frame)
			end
		end)
	end)
end

--- VSCode "Copy Value"
function M.copy_value()
	local item = M.panel:item()
	local v = item and (item.var and item.var.value or (item.kind == "watch" and (S.watch_results[S.watches[item.index]] or {}).result))
	if v then
		vim.fn.setreg("+", v)
		vim.notify("Copied: " .. one_line(v):sub(1, 60))
	end
end

function M.clear_breakpoints()
	if vim.fn.confirm("Remove all breakpoints?", "&Remove\n&Cancel", 2) ~= 1 then
		return
	end
	local bps = require("dap.breakpoints")
	local before = bps.get()
	require("dap").clear_breakpoints()
	local s = session()
	if s then
		local empty = {}
		for b in pairs(before) do
			empty[b] = {}
		end
		s:set_breakpoints(empty)
	end
	M.panel:render()
end

local help_rows = {
	{ "<CR> / 2×click", "expand · select frame · jump to breakpoint · run config" },
	{ "<Tab>", "same as <CR>" },
	{ "a", "add watch expression" },
	{ "e", "edit watch / breakpoint condition / set variable value" },
	{ "x / dd", "remove watch or breakpoint" },
	{ "y", "copy value" },
	{ "D", "remove all breakpoints" },
	{ "q", "close" },
	{ "", "" },
	{ "F5", "start / continue" },
	{ "⇧F5 / F6", "stop / pause" },
	{ "F9", "toggle breakpoint" },
	{ "F10 / F11 / ⇧F11", "step over / into / out" },
	{ "<leader>dw", "add word or selection to WATCH" },
}

M.panel = view.panel({
	name = "debug",
	filetype = "ide_debug",
	title = "Run and Debug",
	width = 44,
	render = render,
	setup_buf = function(p)
		for _, lhs in ipairs({ "<CR>", "o", "<Tab>", "<2-LeftMouse>" }) do
			p:map(lhs, M.activate, "activate")
		end
		p:map("a", function()
			M.add_watch()
		end, "add watch")
		p:map("e", M.edit, "edit")
		p:map("x", M.remove, "remove")
		p:map("dd", M.remove, "remove")
		p:map("y", M.copy_value, "copy value")
		p:map("D", M.clear_breakpoints, "remove all breakpoints")
		p:map("q", function()
			p:close()
		end, "close")
		p:map("?", function()
			view.help("Run and Debug", help_rows)
		end, "help")
	end,
})

function M.setup()
	load_watches()
	api.nvim_create_autocmd("BufEnter", {
		group = api.nvim_create_augroup("ide_debug_panel", { clear = true }),
		callback = function(args)
			if vim.bo[args.buf].buftype == "" and api.nvim_buf_get_name(args.buf) ~= "" then
				S.editor_buf = args.buf
			end
		end,
	})
	api.nvim_create_autocmd("DirChanged", {
		group = "ide_debug_panel",
		callback = load_watches,
	})
end

return M
