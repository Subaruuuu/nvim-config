-- Shared building blocks for the IDE side panels (Source Control, Run and Debug).
--
--   * Renderer: build lines + highlights + per-line items, then paint a buffer.
--   * Panel:    a sidebar window at the far left, VSCode-style. Only one sidebar
--               (nvim-tree, Source Control, Run and Debug) is shown at a time,
--               like VSCode's activity bar switching views.
local api = vim.api

local M = {}

-- ─── Renderer ───────────────────────────────────────────────────────────────

---@class ide.Renderer
---@field lines string[]
---@field hls table[]
---@field virt table<integer, table>
---@field items table<integer, table>
local Renderer = {}
Renderer.__index = Renderer

function M.renderer()
	return setmetatable({ lines = {}, hls = {}, virt = {}, items = {} }, Renderer)
end

--- Add one line made of `{ text, hl_group? }` chunks.
---@param chunks table[]
---@param item? table   metadata returned by Panel:item() when the cursor is on this line
---@param right? table[] virtual text chunks, right aligned
---@return integer row 1-based
function Renderer:line(chunks, item, right)
	local parts, col = {}, 0
	local row = #self.lines -- 0-based row of the new line
	for _, c in ipairs(chunks) do
		local text = c[1] or ""
		if c[2] and #text > 0 then
			self.hls[#self.hls + 1] = { row, col, col + #text, c[2] }
		end
		parts[#parts + 1] = text
		col = col + #text
	end
	self.lines[row + 1] = table.concat(parts)
	self.items[row + 1] = item
	if right then
		self.virt[row] = right
	end
	return row + 1
end

function Renderer:blank()
	self:line({ { "" } })
end

--- Byte width of chunks, for computing clickable column ranges.
function M.width(chunks)
	local n = 0
	for _, c in ipairs(chunks) do
		n = n + #(c[1] or "")
	end
	return n
end

function Renderer:paint(buf, ns)
	if not (buf and api.nvim_buf_is_valid(buf)) then
		return
	end
	vim.bo[buf].modifiable = true
	api.nvim_buf_set_lines(buf, 0, -1, false, self.lines)
	vim.bo[buf].modifiable = false
	vim.bo[buf].modified = false
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	for _, h in ipairs(self.hls) do
		pcall(api.nvim_buf_set_extmark, buf, ns, h[1], h[2], { end_col = h[3], hl_group = h[4] })
	end
	for row, chunks in pairs(self.virt) do
		pcall(api.nvim_buf_set_extmark, buf, ns, row, 0, { virt_text = chunks, virt_text_pos = "right_align" })
	end
end

-- ─── Panel ──────────────────────────────────────────────────────────────────

local panels = {} ---@type table<string, ide.Panel>

local panel_wo = {
	number = false,
	relativenumber = false,
	signcolumn = "no",
	foldcolumn = "0",
	statuscolumn = "",
	colorcolumn = "",
	wrap = false,
	list = false,
	spell = false,
	cursorline = true,
	cursorlineopt = "line",
	winfixwidth = true,
	-- same look as NvChad's nvim-tree sidebar
	winhighlight = "Normal:NvimTreeNormal,NormalNC:NvimTreeNormalNC,EndOfBuffer:NvimTreeEndOfBuffer,WinSeparator:NvimTreeWinSeparator,CursorLine:NvimTreeCursorLine",
}

function M.set_win_opts(win, extra)
	for k, v in pairs(vim.tbl_extend("force", panel_wo, extra or {})) do
		pcall(api.nvim_set_option_value, k, v, { win = win, scope = "local" })
	end
end

---@class ide.Panel
---@field name string
---@field filetype string
---@field title string
---@field width integer
---@field ns integer
---@field items table<integer, table>
---@field bufnr? integer
---@field render_fn fun(self: ide.Panel, r: ide.Renderer)
---@field setup_buf? fun(self: ide.Panel, buf: integer)
---@field on_open? fun(self: ide.Panel, win: integer)
---@field on_close? fun(self: ide.Panel)
local Panel = {}
Panel.__index = Panel

---@return ide.Panel
function M.panel(o)
	local p = setmetatable({
		name = o.name,
		filetype = o.filetype,
		title = o.title,
		width = o.width or 40,
		ns = api.nvim_create_namespace("ide_" .. o.name),
		items = {},
		render_fn = o.render,
		setup_buf = o.setup_buf,
		on_open = o.on_open,
		on_close = o.on_close,
	}, Panel)
	panels[o.name] = p
	return p
end

function Panel:buf()
	if self.bufnr and api.nvim_buf_is_valid(self.bufnr) then
		return self.bufnr
	end
	local b = api.nvim_create_buf(false, true)
	vim.bo[b].buftype = "nofile"
	vim.bo[b].bufhidden = "hide"
	vim.bo[b].swapfile = false
	vim.bo[b].modifiable = false
	pcall(api.nvim_buf_set_name, b, "ide://" .. self.name)
	vim.bo[b].filetype = self.filetype
	self.bufnr = b
	if self.setup_buf then
		self:setup_buf(b)
	end
	return b
end

--- The panel's window in the current tab, if any.
function Panel:win()
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if vim.w[w].ide_panel == self.name then
			return w
		end
	end
end

--- Is the panel visible in any tab? (worth re-rendering)
function Panel:visible()
	return self.bufnr ~= nil and api.nvim_buf_is_valid(self.bufnr) and #vim.fn.win_findbuf(self.bufnr) > 0
end

---@param opts? { focus?: boolean }
function Panel:open(opts)
	opts = opts or {}
	local w = self:win()
	if not w then
		M.claim(self.name)
		local prev = api.nvim_get_current_win()
		vim.cmd("topleft vertical " .. self.width .. "split")
		w = api.nvim_get_current_win()
		api.nvim_win_set_buf(w, self:buf())
		vim.w[w].ide_panel = self.name
		M.set_win_opts(w, { winbar = "%#IdeTitle#  " .. self.title:upper() })
		if self.on_open then
			self:on_open(w)
		end
		if not opts.focus and api.nvim_win_is_valid(prev) then
			api.nvim_set_current_win(prev)
		end
	end
	if opts.focus and api.nvim_win_is_valid(w) then
		api.nvim_set_current_win(w)
	end
	self:render()
	return w
end

function Panel:close()
	local w = self:win()
	if not w then
		return
	end
	if self.on_close then
		self:on_close()
	end
	if api.nvim_win_is_valid(w) and #api.nvim_tabpage_list_wins(0) > 1 then
		api.nvim_win_close(w, true)
	end
end

--- VSCode behaviour: if the view is focused, hide the sidebar; otherwise show and focus it.
function Panel:toggle()
	local w = self:win()
	if w and api.nvim_get_current_win() == w then
		self:close()
	elseif w then
		api.nvim_set_current_win(w)
	else
		self:open({ focus = true })
	end
end

function Panel:render()
	if not (self.bufnr and api.nvim_buf_is_valid(self.bufnr)) then
		return
	end
	local r = M.renderer()
	self:render_fn(r)
	self.items = r.items
	r:paint(self.bufnr, self.ns)
end

do
	local pending = {}
	--- Coalesce bursts of events (DAP responses, git refreshes) into one render.
	function Panel:schedule_render(delay)
		if pending[self.name] then
			return
		end
		pending[self.name] = true
		vim.defer_fn(function()
			pending[self.name] = nil
			self:render()
		end, delay or 30)
	end
end

--- The item under the cursor (or under a given row).
function Panel:item(row)
	row = row or api.nvim_win_get_cursor(0)[1]
	return self.items[row], row
end

function Panel:map(lhs, fn, desc, mode)
	vim.keymap.set(mode or "n", lhs, fn, { buffer = self:buf(), nowait = true, silent = true, desc = desc })
end

-- ─── Sidebar slot ───────────────────────────────────────────────────────────

local function is_tree_win(w)
	return vim.bo[api.nvim_win_get_buf(w)].filetype == "NvimTree"
end

--- Close every other sidebar in this tab so `name` can take the slot.
function M.claim(name)
	for other, p in pairs(panels) do
		if other ~= name then
			p:close()
		end
	end
	if name ~= "tree" and package.loaded["nvim-tree"] then
		pcall(function()
			require("nvim-tree.api").tree.close()
		end)
	end
end

--- Name of the sidebar shown in the current tab: "tree", a panel name, or nil.
function M.active_sidebar()
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if is_tree_win(w) then
			return "tree"
		end
		local name = vim.w[w].ide_panel
		if name and panels[name] then -- skips helper windows such as the SCM message box
			return name
		end
	end
end

--- Close nvim-tree and every IDE panel (used before saving a session).
function M.close_all()
	for _, p in pairs(panels) do
		pcall(function()
			p:close()
		end)
	end
	if package.loaded["nvim-tree"] then
		pcall(function()
			require("nvim-tree.api").tree.close_in_all_tabs()
		end)
	end
end

function M.is_panel_win(w)
	return vim.w[w].ide_panel ~= nil
end

--- A normal editing window in the current tab (not a sidebar, not a float).
--- Prefers the previous window, like VSCode's "last active editor group".
function M.editor_win()
	local function ok(w)
		if not (w and api.nvim_win_is_valid(w)) then
			return false
		end
		if api.nvim_win_get_config(w).relative ~= "" then
			return false
		end
		if M.is_panel_win(w) or is_tree_win(w) then
			return false
		end
		local bt = vim.bo[api.nvim_win_get_buf(w)].buftype
		return bt == "" or bt == "nofile" and vim.bo[api.nvim_win_get_buf(w)].filetype == "nvdash"
	end
	local prev = vim.fn.win_getid(vim.fn.winnr("#"))
	if ok(prev) then
		return prev
	end
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if ok(w) then
			return w
		end
	end
	-- nothing usable: make one to the right of the sidebar
	vim.cmd("botright vnew")
	return api.nvim_get_current_win()
end

--- Floating help listing a panel's keys.
function M.help(title, rows)
	local lines, w = {}, #title
	for _, r in ipairs(rows) do
		local l = string.format("  %-10s %s", r[1], r[2])
		lines[#lines + 1] = l
		w = math.max(w, vim.fn.strdisplaywidth(l))
	end
	local buf = api.nvim_create_buf(false, true)
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	local win = api.nvim_open_win(buf, true, {
		relative = "editor",
		width = w + 2,
		height = #lines,
		row = math.floor((vim.o.lines - #lines) / 2),
		col = math.floor((vim.o.columns - w) / 2),
		style = "minimal",
		border = "rounded",
		title = " " .. title .. " ",
		title_pos = "center",
	})
	for _, k in ipairs({ "q", "<Esc>", "?" }) do
		vim.keymap.set("n", k, function()
			pcall(api.nvim_win_close, win, true)
		end, { buffer = buf, nowait = true })
	end
end

function M.setup()
	local group = api.nvim_create_augroup("ide_view", { clear = true })

	-- nvim-tree opened (via <C-n>/<leader>e) -> it takes the sidebar slot.
	api.nvim_create_autocmd("FileType", {
		group = group,
		pattern = "NvimTree",
		callback = function()
			vim.schedule(function()
				M.claim("tree")
			end)
		end,
	})

	-- `:q` on the last editor window should quit, not leave a lone sidebar.
	api.nvim_create_autocmd("QuitPre", {
		group = group,
		callback = function()
			local cur = api.nvim_get_current_win()
			if M.is_panel_win(cur) then
				return
			end
			local rest, sidebars = 0, {}
			for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
				if w ~= cur and api.nvim_win_get_config(w).relative == "" then
					if M.is_panel_win(w) then
						sidebars[#sidebars + 1] = w
					else
						rest = rest + 1
					end
				end
			end
			if rest == 0 then
				for _, w in ipairs(sidebars) do
					pcall(api.nvim_win_close, w, true)
				end
			end
		end,
	})
end

M.panels = panels
return M
