-- VSCode-like debugging on top of nvim-dap.
--
--   * "Run and Debug" sidebar  (panel.lua)   <leader>dd / :IdeDebug
--   * floating toolbar         (toolbar.lua) shown while a session runs
--   * bottom panel with tabs   (bottom.lua) DEBUG CONSOLE │ debug terminals
--   * VSCode keys              F5 F6 F9 F10 F11 ⇧F5 ⇧F11 ⇧⌘F5
--   * .vscode/launch.json      read automatically (same file VSCode uses)
--   * JavaScript Debug Terminal  <leader>dt / :IdeJsDebugTerminal
--
-- Starting a session switches to the debug layout, exactly like VSCode does.
local api = vim.api

local M = {}
local did_setup = false

local panel = require("ide.debug.panel")
local toolbar = require("ide.debug.toolbar")
local configs = require("ide.debug.configs")
local bottom = require("ide.debug.bottom")

M.opts = {
	console_height = 12,
	-- close the toolbar (always) and the console (if true) when the session ends
	close_console_on_exit = false,
}

local function refresh()
	panel.panel:schedule_render()
	vim.schedule(toolbar.update)
end

--- Debug layout: sidebar + console, focus stays where it was.
function M.open_layout()
	local cur = api.nvim_get_current_win()
	panel.panel:open()
	bottom.ensure() -- console tab, or keep the tab already shown
	if api.nvim_win_is_valid(cur) then
		api.nvim_set_current_win(cur)
	end
	refresh()
end

function M.toggle()
	M.setup()
	panel.panel:toggle()
end

--- F5: continue, or start the selected/picked configuration.
function M.continue()
	local dap = require("dap")
	if dap.session() then
		dap.continue()
	else
		configs.start(api.nvim_get_current_buf())
	end
end

-- ── JavaScript Debug Terminal ──────────────────────────────────────────────
-- Like VSCode's "JavaScript Debug Terminal": a shell where every node process
-- (node app.js, npm run dev, npx jest, ...) attaches to the debugger by itself.
-- js-debug's standalone server has no "node-terminal" type, so this launches
-- the shell itself through js-debug with console = "integratedTerminal": the
-- shell gets js-debug's bootloader in NODE_OPTIONS, and each node started in it
-- shows up as a child session (breakpoints, panel, toolbar as usual).
M.JS_TERMINAL = "JavaScript Debug Terminal"

function M.js_terminal_config()
	return {
		type = "pwa-node",
		request = "launch",
		name = M.JS_TERMINAL,
		runtimeExecutable = vim.o.shell,
		-- "-i": same interactive shell, but argv ~= 'shell' so Neovim's default
		-- TermClose handler doesn't wipe the buffer (and the bottom panel) on exit
		runtimeArgs = { "-i" },
		console = "integratedTerminal",
		cwd = "${workspaceFolder}",
		sourceMaps = true,
		skipFiles = { "<node_internals>/**" },
		-- don't read source maps of npm / node_modules (noise, slow), like VSCode
		resolveSourceMapLocations = { "${workspaceFolder}/**", "!**/node_modules/**" },
	}
end

local function js_terminal_buf()
	for _, b in ipairs(api.nvim_list_bufs()) do
		if vim.bo[b].buftype == "terminal" and api.nvim_buf_get_name(b):find(M.JS_TERMINAL, 1, true) then
			local job = vim.b[b].terminal_job_id
			if job and vim.fn.jobwait({ job }, 0)[1] == -1 then -- still running
				return b
			end
		end
	end
end

--- Open (or focus) the JavaScript Debug Terminal, in insert mode.
function M.js_debug_terminal()
	M.setup()
	local b = js_terminal_buf()
	if not b then
		require("dap").run(M.js_terminal_config(), { new = true })
		vim.wait(5000, function()
			b = js_terminal_buf()
			return b ~= nil
		end, 50)
	end
	if not b then
		return vim.notify("JavaScript Debug Terminal did not start (see :DapShowLog)", vim.log.levels.ERROR)
	end
	bottom.show(b, { focus = true })
	vim.cmd.startinsert()
end

-- ── Stop / Disconnect, VSCode semantics ────────────────────────────────────
-- A node process started in the debug terminal is a child session named
-- "server.js [1234]". js-debug's standalone server only *detaches* when such
-- a child is terminated (the process keeps running), and terminating the
-- parent kills the whole shell. So Stop kills that process itself.

--- pid of a debug-terminal child session, if `s` is one
function M.child_pid(s)
	if s and s.parent then
		return tonumber(((s.config or {}).name or ""):match("%[(%d+)%]%s*$"))
	end
end

--- Is `s` the JavaScript Debug Terminal's own (shell) session?
function M.is_terminal_session(s)
	return s ~= nil and s.parent == nil and (s.config or {}).name == M.JS_TERMINAL
end

--- Stop (⇧F5): end the debugged program.
function M.stop()
	local dap = require("dap")
	local s = dap.session()
	local pid = M.child_pid(s)
	if pid then
		local uv = vim.uv
		uv.kill(pid, "sigterm") -- works while paused too (default action, no JS runs)
		vim.defer_fn(function()
			if uv.kill(pid, 0) == 0 then
				uv.kill(pid, "sigkill")
			end
		end, 3000)
		return
	end
	dap.terminate()
end

--- Disconnect: detach the debugger, leave the program running.
function M.disconnect()
	require("dap").disconnect({ terminateDebuggee = false })
end

local function visual_text()
	local s, e = vim.fn.getpos("v"), vim.fn.getpos(".")
	local lines = vim.fn.getregion(s, e, { type = vim.fn.mode() })
	return table.concat(lines, "\n")
end

function M.setup()
	if did_setup then
		return
	end
	did_setup = true

	local dap = require("dap")
	panel.setup()
	toolbar.setup()

	-- ── session events → views ────────────────────────────────────────────
	local L = dap.listeners
	L.after.event_initialized["ide"] = function(session)
		-- a program started in the debug terminal: it is what the toolbar, F-keys
		-- and Stop act on (not the shell around it), like VSCode
		if session.parent and dap.session() ~= session then
			dap.set_session(session)
		end
		panel.on_session_start(session)
		vim.schedule(M.open_layout)
	end
	L.after.event_stopped["ide"] = function(_, body)
		panel.on_stopped(body)
		refresh()
	end
	for _, ev in ipairs({ "event_continued", "continue", "next", "stepIn", "stepOut", "stepBack", "reverseContinue" }) do
		L.after[ev]["ide"] = function()
			panel.invalidate()
			refresh()
		end
	end
	for _, ev in ipairs({ "scopes", "variables", "stackTrace", "threads", "event_thread", "setBreakpoints", "setExceptionBreakpoints", "pause" }) do
		L.after[ev]["ide"] = refresh
	end
	local function ended()
		vim.schedule(function()
			-- a debug-terminal program ended while focused: back to a live session
			local cur = dap.session()
			if cur and cur.closed then
				dap.set_session(nil)
			end
			if dap.session() then
				return refresh() -- a parent/child session is still alive
			end
			toolbar.hide()
			if M.opts.close_console_on_exit then
				bottom.close()
			end
			bottom.refresh()
			panel.panel:schedule_render()
		end)
	end
	L.after.event_terminated["ide"] = ended
	L.after.event_exited["ide"] = ended
	L.after.disconnect["ide"] = ended

	-- Make VSCode launch.json files work unchanged:
	--   "type": "node"                       -> js-debug's pwa-node adapter here
	--   "processId": "${command:pickProcess}" -> nvim-dap's process picker
	L.on_config["ide.vscode_compat"] = function(config)
		local c = config
		local function copy()
			if c == config then
				c = vim.deepcopy(config)
			end
		end
		if c.type == "node" and dap.adapters["pwa-node"] and not dap.adapters.node then
			copy()
			c.type = "pwa-node"
		end
		if c.processId == "${command:pickProcess}" then
			copy()
			c.processId = require("dap.utils").pick_process
		end
		return c
	end

	-- Debug Console + session terminals as tabs of one bottom panel; code opens
	-- in an editor window when stopping (bottom.lua)
	bottom.setup({ height = M.opts.console_height })

	-- ── keys ──────────────────────────────────────────────────────────────
	local function map(lhs, fn, desc, mode)
		vim.keymap.set(mode or "n", lhs, fn, { desc = "debug: " .. desc })
	end
	local function bp_changed(fn)
		return function()
			fn()
			panel.panel:schedule_render()
		end
	end

	-- VSCode function keys (shifted F-keys arrive as F13+ in many terminals)
	map("<F5>", M.continue, "start / continue")
	map("<F6>", dap.pause, "pause")
	map("<F9>", bp_changed(dap.toggle_breakpoint), "toggle breakpoint")
	map("<F10>", dap.step_over, "step over")
	map("<F11>", dap.step_into, "step into")
	map("<F12>", dap.step_out, "step out")
	for _, lhs in ipairs({ "<S-F5>", "<F17>" }) do
		map(lhs, M.stop, "stop")
	end
	for _, lhs in ipairs({ "<S-F11>", "<F23>" }) do
		map(lhs, dap.step_out, "step out")
	end
	for _, lhs in ipairs({ "<C-S-F5>", "<D-S-F5>", "<F29>" }) do
		map(lhs, dap.restart, "restart")
	end

	-- <leader>d… (your existing db/dB/dL/dr/dl/dh/dp/df stay in lua/plugins/dap.lua)
	map("<leader>dd", M.toggle, "Run and Debug panel")
	map("<leader>dc", bp_changed(function()
		vim.ui.input({ prompt = "Breakpoint condition: " }, function(c)
			if c and c ~= "" then
				dap.set_breakpoint(c)
				panel.panel:schedule_render()
			end
		end)
	end), "conditional breakpoint")
	map("<leader>dC", dap.run_to_cursor, "run to cursor")
	map("<leader>dt", M.js_debug_terminal, "JavaScript Debug Terminal")
	map("<leader>dr", function()
		bottom.show("console", { focus = true })
		vim.cmd("startinsert!")
	end, "Debug Console")
	map("<leader>dx", M.stop, "stop")
	map("<leader>dw", function()
		panel.add_watch(vim.fn.expand("<cexpr>"))
		panel.panel:open()
	end, "add to watch")
	map("<leader>dw", function()
		panel.add_watch(visual_text())
		vim.cmd("normal! \27")
		panel.panel:open()
	end, "add selection to watch", "v")
	map("<leader>du", function()
		require("dapui").toggle()
	end, "toggle nvim-dap-ui (classic)")

	api.nvim_create_user_command("IdeJsDebugTerminal", M.js_debug_terminal, { desc = M.JS_TERMINAL })
	api.nvim_create_user_command("IdeLaunchJson", configs.edit_launch_json, { desc = "Open/create .vscode/launch.json" })
end

return M
