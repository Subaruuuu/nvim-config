-- VSCode-style diff editor: left = old version (read-only), right = new version.
-- Opens in its own tab ("diff tab") together with the Source Control sidebar, and
-- re-uses that tab when you open another file's changes from the panel.
local api = vim.api
local git = require("ide.scm.git")
local view = require("ide.view")

local M = {}
local seq = 0

local function scratch(label, path, lines, ft)
	seq = seq + 1
	local b = api.nvim_create_buf(false, true)
	pcall(api.nvim_buf_set_name, b, ("ide://git/%s/%s#%d"):format(label, path, seq))
	api.nvim_buf_set_lines(b, 0, -1, false, lines)
	vim.bo[b].buftype = "nofile"
	vim.bo[b].bufhidden = "wipe"
	vim.bo[b].swapfile = false
	vim.bo[b].modifiable = false
	vim.bo[b].modified = false
	if ft and ft ~= "" then
		vim.bo[b].filetype = ft
	end
	vim.keymap.set("n", "q", M.close, { buffer = b, nowait = true, desc = "close diff" })
	return b
end

local function editor_wins()
	local wins = {}
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if api.nvim_win_get_config(w).relative == "" and not view.is_panel_win(w) then
			wins[#wins + 1] = w
		end
	end
	return wins
end

--- Get a clean editor area in a diff tab; returns the window to draw into.
local function prepare_tab()
	if vim.t.ide_diff then
		pcall(vim.cmd, "diffoff!")
		local wins = editor_wins()
		for i = 2, #wins do
			pcall(api.nvim_win_close, wins[i], true)
		end
		if wins[1] then
			api.nvim_set_current_win(wins[1])
			return wins[1], nil
		end
	end
	vim.cmd("tabnew")
	vim.t.ide_diff = true
	return api.nvim_get_current_win(), api.nvim_get_current_buf()
end

--- Open the changes of one entry.
---@param root string
---@param entry ide.git.Entry
---@param group "changes"|"staged"|"merge"
function M.open(root, entry, group)
	local abs = root .. "/" .. entry.path
	local ft = vim.filetype.match({ filename = abs }) or ""

	-- No meaningful "before" side: untracked files and merge conflicts open as-is.
	if entry.untracked or group == "merge" then
		local w = view.editor_win()
		api.nvim_set_current_win(w)
		vim.cmd("edit " .. vim.fn.fnameescape(abs))
		return
	end

	local left_label, left_lines, right_label
	local right_buf -- nil -> the real file
	if group == "staged" then
		left_label = "HEAD"
		left_lines = entry.status == "A" and {} or git.show(root, "HEAD", entry.orig or entry.path)
		right_label = "Index"
		right_buf = scratch("INDEX", entry.path, entry.status == "D" and {} or git.show(root, "", entry.path), ft)
	else
		left_label = "Index"
		left_lines = git.show(root, "", entry.path)
		right_label = "Working Tree"
		if entry.status == "D" then
			right_buf = scratch("DELETED", entry.path, {}, ft)
		end
	end
	local left_buf = scratch(left_label:upper(), entry.orig or entry.path, left_lines, ft)

	local w_left, empty_buf = prepare_tab()
	api.nvim_win_set_buf(w_left, left_buf)
	vim.cmd("rightbelow vsplit")
	local w_right = api.nvim_get_current_win()
	if right_buf then
		api.nvim_win_set_buf(w_right, right_buf)
	else
		vim.cmd("edit " .. vim.fn.fnameescape(abs))
	end

	local name = entry.path
	vim.wo[w_left].winbar = ("%%#IdeMuted#  %s %%#IdeTitle#(%s)"):format(name, left_label)
	vim.wo[w_right].winbar = ("%%#IdeMuted#  %s %%#IdeTitle#(%s)"):format(name, right_label)
	for _, w in ipairs({ w_left, w_right }) do
		api.nvim_win_call(w, function()
			vim.cmd("diffthis")
		end)
	end

	-- `tabnew` leaves an empty [No Name] buffer behind; drop it.
	if empty_buf and api.nvim_buf_is_valid(empty_buf) and #vim.fn.win_findbuf(empty_buf) == 0 then
		pcall(api.nvim_buf_delete, empty_buf, {})
	end

	-- Keep the sidebar next to the diff, like VSCode.
	require("ide.scm").panel:open()
	api.nvim_set_current_win(w_right)
	pcall(vim.cmd, "normal! gg]c")
end

--- Close the diff tab (or just leave diff mode if it is the last tab).
function M.close()
	if not vim.t.ide_diff then
		return
	end
	if #api.nvim_list_tabpages() > 1 then
		vim.cmd("tabclose")
	else
		pcall(vim.cmd, "diffoff!")
		vim.t.ide_diff = nil
		for _, w in ipairs(editor_wins()) do
			vim.wo[w].winbar = ""
		end
	end
end

return M
