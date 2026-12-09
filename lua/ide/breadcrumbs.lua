-- VSCode-like breadcrumbs in the winbar (above each file window, below the tabs):
--     server > lib > stats >  aggregate.js > 󰊕 module.exports > 󰊕 build
-- The symbols after the file are the named functions / classes around the
-- cursor, read from the treesitter tree highlighting already built: a walk up
-- from the cursor node (a few dozen steps), debounced on CursorMoved. No LSP
-- requests, no whole-file scans.
-- Path is relative to the working directory (or ~). Shown only on normal file
-- windows; sidebars, terminals, floats, diff views and windows whose winbar
-- someone else set (diff labels, panel titles) are left alone.
-- Colours: IdeCrumb (path) / IdeCrumbSep, defined in lua/themes/cobalt2.lua
-- (VSCode's #888d91); other themes fall back to their Comment colour.
local M = {}

local api = vim.api
local EXPR = "%{%v:lua.require'ide.breadcrumbs'.render()%}"
local SEP = " > "

local function esc(s)
	return (s:gsub("%%", "%%%%"))
end

-- ─── symbols around the cursor (treesitter) ─────────────────────────────────

local MAX_SYMBOLS, MAX_NAME = 4, 40

-- node type -> kind; covers JS/TS, Lua, Python, Go, Rust, C and friends
local function kind_of(t)
	if t:find("class") or t:find("interface") or t:find("struct") or t == "impl_item" or t == "enum_declaration" then
		return "class"
	end
	if t:find("method") then
		return "method"
	end
	if t:find("function") or t == "arrow_function" or t == "func_literal" or t == "lambda" then
		return "function"
	end
end

local ICON = { class = "󰠱 ", method = "󰆧 ", ["function"] = "󰊕 " }
local ICON_HL = { class = "IdeCrumbClass", method = "IdeCrumbFunction", ["function"] = "IdeCrumbFunction" }

local function text(node, buf)
	local ok, s = pcall(vim.treesitter.get_node_text, node, buf)
	if not ok or not s then
		return nil
	end
	s = s:gsub("%s+", " ")
	if #s > MAX_NAME then
		s = s:sub(1, MAX_NAME - 1) .. "…"
	end
	return s
end

--- Name of a function/class node: its own `name`, or what it is assigned to
--- (`const f = () => {}`, `module.exports = function`, `{ key: function }`).
local function name_of(node, buf)
	local n = node:field("name")[1]
	if n then
		return text(n, buf)
	end
	local parent = node:parent()
	if not parent then
		return nil
	end
	local pt = parent:type()
	local target
	if pt == "variable_declarator" or pt == "field_definition" or pt == "public_field_definition" then
		target = parent:field("name")[1] or parent:field("property")[1]
	elseif pt == "assignment_expression" or pt == "assignment" then
		target = parent:field("left")[1]
	elseif pt == "pair" then
		target = parent:field("key")[1]
	elseif pt == "field" then -- Lua table field `x = function() end`
		target = parent:field("name")[1]
	elseif pt == "expression_list" then -- Lua `M.x = function() end`
		local assign = parent:parent()
		if assign and assign:type() == "assignment_statement" then
			local vars = assign:field("left")[1] or assign:child(0)
			target = vars
		end
	end
	return target and text(target, buf) or nil
end

--- Formatted "> 󰊕 a > 󰊕 b" for the cursor position in `win`, or "".
local function symbols_for(win)
	local buf = api.nvim_win_get_buf(win)
	local ok_p, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
	if not ok_p or not parser then
		return ""
	end
	local cur = api.nvim_win_get_cursor(win)
	local ok, node = pcall(vim.treesitter.get_node, {
		bufnr = buf,
		pos = { cur[1] - 1, cur[2] },
		ignore_injections = true,
	})
	if not ok or not node then
		return ""
	end
	local items = {}
	while node do
		local kind = kind_of(node:type())
		if kind then
			local name = name_of(node, buf)
			if name then -- anonymous callbacks are skipped, like VSCode's tidy view
				table.insert(items, 1, { kind = kind, name = name })
			end
		end
		node = node:parent()
	end
	while #items > MAX_SYMBOLS do
		table.remove(items, 1)
	end
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = "%#IdeCrumbSep#" .. SEP .. "%#" .. ICON_HL[it.kind] .. "#" .. ICON[it.kind] .. "%#IdeCrumb#" .. esc(it.name)
	end
	return table.concat(out), #items
end

M._symbols_for = symbols_for -- for tests / benchmarks

local timer = vim.uv.new_timer()

--- Recompute the symbols of the current window (debounced).
local function schedule_symbols()
	timer:stop()
	timer:start(100, 0, vim.schedule_wrap(function()
		local win = api.nvim_get_current_win()
		if not (api.nvim_win_is_valid(win) and vim.wo[win].winbar == EXPR) then
			return
		end
		local s = symbols_for(win)
		if vim.w[win].ide_crumb_symbols ~= s then
			vim.w[win].ide_crumb_symbols = s
			pcall(api.nvim__redraw, { win = win, winbar = true })
		end
	end))
end

function M.render()
	local win = vim.g.statusline_winid or api.nvim_get_current_win()
	if not api.nvim_win_is_valid(win) then
		return ""
	end
	local buf = api.nvim_win_get_buf(win)
	local name = api.nvim_buf_get_name(buf)
	if name == "" or vim.bo[buf].buftype ~= "" then
		return ""
	end

	local rel = vim.fn.fnamemodify(name, ":~:.")
	local parts = vim.split(rel, "/", { plain = true, trimempty = true })
	local file = table.remove(parts)

	local icon, icon_hl = "", nil
	local ok, devicons = pcall(require, "nvim-web-devicons")
	if ok then
		icon, icon_hl = devicons.get_icon(file, vim.fn.fnamemodify(file, ":e"), { default = true })
	end
	local modified = vim.bo[buf].modified and " ●" or ""
	local symbols = vim.w[win].ide_crumb_symbols or ""
	local symbols_len = vim.fn.strdisplaywidth((symbols:gsub("%%#[^#]*#", ""):gsub("%%%%", "%%")))

	-- drop leading folders until it fits, like VSCode does when narrow
	local width = api.nvim_win_get_width(win) - 2
	local function plain_len(with_symbols)
		local n = #file + #modified + 3 + (with_symbols and symbols_len or 0)
		for _, p in ipairs(parts) do
			n = n + vim.fn.strdisplaywidth(p) + #SEP
		end
		return n
	end
	local cut = false
	while #parts > 0 and plain_len() > width do
		table.remove(parts, 1)
		cut = true
	end

	local out = { "%#IdeCrumb# " }
	if cut then
		out[#out + 1] = "…" .. "%#IdeCrumbSep#" .. SEP .. "%#IdeCrumb#"
	end
	for _, p in ipairs(parts) do
		out[#out + 1] = esc(p) .. "%#IdeCrumbSep#" .. SEP .. "%#IdeCrumb#"
	end
	if icon and icon ~= "" then
		out[#out + 1] = (icon_hl and ("%#" .. icon_hl .. "#") or "") .. icon .. " %#IdeCrumb#"
	end
	out[#out + 1] = esc(file) .. modified
	if plain_len(true) <= width then -- symbols only when they fit (path wins)
		out[#out + 1] = symbols
	end
	return table.concat(out)
end

local function eligible(win)
	if not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).relative ~= "" then
		return false
	end
	if vim.w[win].ide_panel or vim.wo[win].diff then
		return false
	end
	local buf = api.nvim_win_get_buf(win)
	return vim.bo[buf].buftype == "" and api.nvim_buf_get_name(buf) ~= ""
end

--- Add, keep or remove our winbar on one window.
function M.update(win)
	win = win or api.nvim_get_current_win()
	if not api.nvim_win_is_valid(win) then
		return
	end
	local current = vim.wo[win].winbar
	-- a split inherits the winbar of the window it came from: adopt it
	local ours = vim.w[win].ide_breadcrumbs or current == EXPR
	if ours and current ~= EXPR then
		-- someone else (diff labels, ...) replaced it: theirs now
		vim.w[win].ide_breadcrumbs = nil
		return
	end
	if eligible(win) then
		if current == "" then
			vim.wo[win].winbar = EXPR
			vim.w[win].ide_breadcrumbs = true
		end
	elseif ours then
		vim.wo[win].winbar = ""
		vim.w[win].ide_breadcrumbs = nil
	end
end

function M.setup()
	api.nvim_set_hl(0, "IdeCrumb", { link = "Comment", default = true })
	api.nvim_set_hl(0, "IdeCrumbSep", { link = "IdeCrumb", default = true })
	api.nvim_set_hl(0, "IdeCrumbFunction", { link = "@keyword.function", default = true })
	api.nvim_set_hl(0, "IdeCrumbClass", { link = "@type", default = true })

	local group = api.nvim_create_augroup("ide_breadcrumbs", { clear = true })
	api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "BufFilePost", "FileType", "TermOpen" }, {
		group = group,
		callback = function()
			-- after other plugins (diff view, panels) have set up the window
			vim.schedule(function()
				for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
					M.update(w)
				end
			end)
		end,
	})
	api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufEnter", "WinEnter", "TextChanged", "InsertLeave" }, {
		group = group,
		callback = schedule_symbols,
	})
	for _, w in ipairs(api.nvim_list_wins()) do
		M.update(w)
	end
end

return M
