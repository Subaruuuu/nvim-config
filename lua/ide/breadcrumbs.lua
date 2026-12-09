-- VSCode-like breadcrumbs in the winbar (above each file window, below the tabs):
--     server > lib > stats >  aggregate.js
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

	-- drop leading folders until it fits, like VSCode does when narrow
	local width = api.nvim_win_get_width(win) - 2
	local function plain_len()
		local n = #file + #modified + 3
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
	for _, w in ipairs(api.nvim_list_wins()) do
		M.update(w)
	end
end

return M
