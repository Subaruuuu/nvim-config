-- Floating debug toolbar at the top of the editor, like VSCode's.
-- Buttons are clickable with the mouse (`mouse=a`); every button also has an F-key.
local api = vim.api

local M = {}

local ns = api.nvim_create_namespace("ide_debug_toolbar")
local buf, win
local spans = {}

local function buttons()
	local dap = require("dap")
	local ide = require("ide.debug")
	local s = dap.session()
	local paused = s and s.stopped_thread_id ~= nil
	local list = {
		paused and { icon = "󰐊", hl = "IdeToolbarGo", tip = "Continue F5", fn = dap.continue }
			or { icon = "󰏤", hl = "IdeToolbarIcon", tip = "Pause F6", fn = dap.pause },
		{ icon = "󰆷", hl = "IdeToolbarIcon", tip = "Step Over F10", fn = dap.step_over },
		{ icon = "󰆹", hl = "IdeToolbarIcon", tip = "Step Into F11", fn = dap.step_into },
		{ icon = "󰆸", hl = "IdeToolbarIcon", tip = "Step Out ⇧F11", fn = dap.step_out },
	}
	-- restart: whole launches only (a program started in the debug terminal is
	-- restarted by running it again there)
	if s and not s.parent then
		list[#list + 1] = { icon = "󰜉", hl = "IdeToolbarGo", tip = "Restart ⇧⌘F5", fn = dap.restart }
	end
	-- disconnect: attach sessions and debug-terminal programs, like VSCode
	if s and (s.parent or (s.config or {}).request == "attach") then
		list[#list + 1] = { icon = "󰚦", hl = "IdeToolbarIcon", tip = "Disconnect", fn = ide.disconnect }
	end
	list[#list + 1] = { icon = "󰓛", hl = "IdeToolbarStop", tip = "Stop ⇧F5", fn = ide.stop }
	return list
end

local function click()
	local col = api.nvim_win_get_cursor(0)[2]
	-- leave the toolbar before acting, so dap jumps happen in the editor
	vim.cmd("wincmd p")
	for _, s in ipairs(spans) do
		if col >= s.s and col < s.e then
			s.fn()
			return
		end
	end
end

local function ensure_buf()
	if buf and api.nvim_buf_is_valid(buf) then
		return buf
	end
	buf = api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "hide"
	vim.bo[buf].filetype = "ide_debug_toolbar"
	for _, lhs in ipairs({ "<LeftRelease>", "<CR>" }) do
		vim.keymap.set("n", lhs, click, { buffer = buf, nowait = true, silent = true })
	end
	vim.keymap.set("n", "q", "<cmd>wincmd p<cr>", { buffer = buf, nowait = true })
	return buf
end

function M.update()
	local dap = require("dap")
	local s = dap.session()
	-- only the debug terminal's shell is left (no program running in it):
	-- nothing to step or stop, like VSCode
	if not s or s.closed or require("ide.debug").is_terminal_session(s) then
		return M.hide()
	end
	local b = ensure_buf()
	local text, col = { " " }, 1
	local hls = {}
	spans = {}
	for _, btn in ipairs(buttons()) do
		local chunk = " " .. btn.icon .. " "
		spans[#spans + 1] = { s = col, e = col + #chunk, fn = btn.fn }
		hls[#hls + 1] = { col, col + #chunk, btn.hl }
		text[#text + 1] = chunk
		col = col + #chunk
	end
	text[#text + 1] = " "
	local line = table.concat(text)
	vim.bo[b].modifiable = true
	api.nvim_buf_set_lines(b, 0, -1, false, { line })
	vim.bo[b].modifiable = false
	api.nvim_buf_clear_namespace(b, ns, 0, -1)
	for _, h in ipairs(hls) do
		api.nvim_buf_set_extmark(b, ns, 0, h[1], { end_col = h[2], hl_group = h[3] })
	end

	local width = vim.fn.strdisplaywidth(line)
	local cfg = {
		relative = "editor",
		row = 1,
		col = math.max(0, math.floor((vim.o.columns - width) / 2)),
		width = width,
		height = 1,
		style = "minimal",
		border = "rounded",
		focusable = true,
		zindex = 60,
		title = " " .. ((dap.session().config or {}).name or "debug") .. " ",
		title_pos = "center",
	}
	if win and api.nvim_win_is_valid(win) then
		api.nvim_win_set_config(win, cfg)
	else
		win = api.nvim_open_win(b, false, cfg)
		vim.wo[win].winhighlight = "Normal:IdeToolbar,FloatBorder:IdeToolbar,FloatTitle:IdeTitle"
	end
end

function M.hide()
	if win and api.nvim_win_is_valid(win) then
		pcall(api.nvim_win_close, win, true)
	end
	win = nil
end

function M.setup()
	api.nvim_create_autocmd("VimResized", {
		group = api.nvim_create_augroup("ide_debug_toolbar", { clear = true }),
		callback = function()
			if win then
				M.update()
			end
		end,
	})
end

return M
