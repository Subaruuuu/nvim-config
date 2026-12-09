-- Source Control sidebar, modelled on VSCode's SCM view:
--
--   ┌ SOURCE CONTROL ──────────────┐
--   │ Message (Ctrl+S to commit)   │  <- commit message box (real editable buffer)
--   ├──────────────────────────────┤
--   │  main ↑1 ↓0                 │
--   │ [✓ Commit] [↑ Push] [↓ Pull] │  <- clickable buttons
--   │ ▾ Staged Changes          2  │
--   │     init.lua  lua/ide     M  │
--   │ ▾ Changes                 3  │
--   │     README.md             M  │
--   └──────────────────────────────┘
--
-- <CR> / double-click on a file opens a side-by-side diff (see diff.lua).
-- `?` in the panel lists every key.
local api = vim.api
local git = require("ide.scm.git")
local view = require("ide.view")

local M = {}

local state = {
	root = nil, ---@type string?
	status = nil, ---@type ide.git.Status?
	error = nil, ---@type string?
	busy = nil, ---@type string? e.g. "Pushing…"
	collapsed = {}, ---@type table<string, boolean>
	msg_buf = nil, ---@type integer?
}

local groups = {
	{ id = "merge", title = "Merge Changes" },
	{ id = "staged", title = "Staged Changes" },
	{ id = "changes", title = "Changes" },
}

local status_hl = {
	M = "IdeModified",
	T = "IdeModified",
	A = "IdeAdded",
	R = "IdeAdded",
	C = "IdeAdded",
	D = "IdeDeleted",
	U = "IdeUntracked",
	["!"] = "IdeConflict",
}

local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, { title = "Source Control" })
end

local function icon_for(path)
	local ok, devicons = pcall(require, "nvim-web-devicons")
	if not ok then
		return "", "IdeMuted"
	end
	local name = vim.fn.fnamemodify(path, ":t")
	local icon, hl = devicons.get_icon(name, vim.fn.fnamemodify(name, ":e"), { default = true })
	return icon or "", hl or "IdeMuted"
end

-- ─── commit message box ─────────────────────────────────────────────────────

local msg_ns = api.nvim_create_namespace("ide_scm_msg")

local function message()
	if not (state.msg_buf and api.nvim_buf_is_valid(state.msg_buf)) then
		return ""
	end
	local lines = api.nvim_buf_get_lines(state.msg_buf, 0, -1, false)
	return vim.trim(table.concat(lines, "\n"))
end

local function update_placeholder()
	local b = state.msg_buf
	if not (b and api.nvim_buf_is_valid(b)) then
		return
	end
	api.nvim_buf_clear_namespace(b, msg_ns, 0, -1)
	if message() == "" then
		local branch = state.status and state.status.branch or "HEAD"
		api.nvim_buf_set_extmark(b, msg_ns, 0, 0, {
			virt_text = { { ("Message (Ctrl+S to commit on '%s')"):format(branch), "IdeMuted" } },
			virt_text_pos = "overlay",
		})
	end
end

local function msg_buffer()
	if state.msg_buf and api.nvim_buf_is_valid(state.msg_buf) then
		return state.msg_buf
	end
	local b = api.nvim_create_buf(false, true)
	vim.bo[b].buftype = "nofile"
	vim.bo[b].bufhidden = "hide"
	vim.bo[b].swapfile = false
	pcall(api.nvim_buf_set_name, b, "ide://scm-message")
	vim.bo[b].filetype = "gitcommit"
	state.msg_buf = b
	for _, mode in ipairs({ "n", "i" }) do
		for _, lhs in ipairs({ "<C-s>", "<C-CR>" }) do
			vim.keymap.set(mode, lhs, function()
				vim.cmd("stopinsert")
				M.commit()
			end, { buffer = b, desc = "commit" })
		end
	end
	vim.keymap.set("n", "<Esc>", function()
		local w = M.panel:win()
		if w then
			api.nvim_set_current_win(w)
		end
	end, { buffer = b, desc = "back to changes list" })
	api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufEnter" }, {
		buffer = b,
		callback = update_placeholder,
	})
	return b
end

local function msg_win()
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if vim.w[w].ide_panel == "scm_msg" then
			return w
		end
	end
end

-- ─── data ───────────────────────────────────────────────────────────────────

function M.refresh()
	local root = git.root()
	state.root = root
	if not root then
		state.status, state.error = nil, nil
		M.panel:render()
		return
	end
	git.status(root, function(st, err)
		state.status, state.error = st, err
		M.panel:render()
		update_placeholder()
	end)
end

local refresh_timer
local function refresh_soon()
	if not M.panel:visible() then
		return
	end
	if refresh_timer then
		refresh_timer:stop()
	end
	refresh_timer = vim.defer_fn(function()
		refresh_timer = nil
		M.refresh()
	end, 150)
end

--- Run a git operation, show errors, refresh afterwards.
local function op(label, fn)
	state.busy = label
	M.panel:render()
	fn(function(ok, _, err)
		state.busy = nil
		if not ok then
			notify(label:gsub("…", "") .. " failed:\n" .. vim.trim(err), vim.log.levels.ERROR)
		end
		M.refresh()
	end)
end

-- ─── actions ────────────────────────────────────────────────────────────────

local function paths(entries)
	return vim.tbl_map(function(e)
		return e.path
	end, entries)
end

--- Entries the action applies to: a file line, or every file of a section line.
local function target(item)
	if not item or not state.status then
		return nil
	end
	if item.kind == "file" then
		return item.group, { item.entry }
	elseif item.kind == "group" then
		return item.group, state.status[item.group]
	end
end

function M.stage(item)
	local group, entries = target(item or M.panel:item())
	if not entries or group == "staged" or #entries == 0 then
		return
	end
	op("Staging…", function(done)
		git.stage(state.root, paths(entries), done)
	end)
end

function M.unstage(item)
	local group, entries = target(item or M.panel:item())
	if not entries or group ~= "staged" or #entries == 0 then
		return
	end
	op("Unstaging…", function(done)
		git.unstage(state.root, paths(entries), state.status.initial, done)
	end)
end

function M.toggle_stage()
	local item = M.panel:item()
	if item and item.group == "staged" then
		M.unstage(item)
	else
		M.stage(item)
	end
end

function M.stage_all()
	local st = state.status
	if st and (#st.merge + #st.changes) > 0 then
		op("Staging…", function(done)
			git.run({ "add", "-A" }, { cwd = state.root }, done)
		end)
	end
end

function M.unstage_all()
	M.unstage({ kind = "group", group = "staged" })
end

function M.discard()
	local group, entries = target(M.panel:item())
	if not entries or group ~= "changes" or #entries == 0 then
		return
	end
	local what = #entries == 1 and ("'" .. entries[1].path .. "'") or (#entries .. " files")
	local untracked = #vim.tbl_filter(function(e)
		return e.untracked
	end, entries)
	local msg = ("Are you sure you want to discard changes in %s?"):format(what)
	if untracked > 0 then
		msg = msg .. ("\n%d untracked file(s) will be DELETED."):format(untracked)
	end
	msg = msg .. "\nThis is IRREVERSIBLE!"
	if vim.fn.confirm(msg, "&Discard\n&Cancel", 2, "Warning") ~= 1 then
		return
	end
	op("Discarding…", function(done)
		git.discard(state.root, entries, done)
	end)
end

function M.open_diff()
	local item = M.panel:item()
	if item and item.kind == "file" then
		require("ide.scm.diff").open(state.root, item.entry, item.group)
	end
end

function M.open_file()
	local item = M.panel:item()
	if item and item.kind == "file" then
		local abs = state.root .. "/" .. item.entry.path
		if vim.uv.fs_stat(abs) then
			api.nvim_set_current_win(view.editor_win())
			vim.cmd("edit " .. vim.fn.fnameescape(abs))
		end
	end
end

---@param opts? { amend?: boolean }
function M.commit(opts)
	opts = opts or {}
	local st = state.status
	if not st then
		return
	end
	local msg = message()
	if msg == "" and not opts.amend then
		notify("Please provide a commit message.", vim.log.levels.WARN)
		M.focus_message()
		return
	end

	local function run(stage_all)
		op(opts.amend and "Amending…" or "Committing…", function(done)
			local function commit()
				git.commit(state.root, msg, { amend = opts.amend }, function(ok, out, err)
					if ok then
						if state.msg_buf and api.nvim_buf_is_valid(state.msg_buf) then
							api.nvim_buf_set_lines(state.msg_buf, 0, -1, false, {})
						end
						notify(vim.trim(out):match("^[^\n]*"))
					end
					done(ok, out, err)
				end)
			end
			if stage_all then
				git.run({ "add", "-A" }, { cwd = state.root }, function(ok, out, err)
					if not ok then
						return done(ok, out, err)
					end
					commit()
				end)
			else
				commit()
			end
		end)
	end

	if #st.staged == 0 and not opts.amend then
		if #st.changes == 0 and #st.merge == 0 then
			notify("There are no changes to commit.")
			return
		end
		-- VSCode's "smart commit" prompt
		local choice = vim.fn.confirm(
			"There are no staged changes to commit.\n\nWould you like to stage all your changes and commit them directly?",
			"&Yes\n&Cancel",
			2,
			"Question"
		)
		if choice ~= 1 then
			return
		end
		return run(true)
	end
	run(false)
end

local function remote_op(kind)
	local st = state.status
	if not st then
		return
	end
	local args
	if kind == "push" then
		if st.upstream then
			args = { "push" }
		else
			local remote = git.default_remote(state.root)
			if not remote then
				notify("This repository has no remote to push to.", vim.log.levels.WARN)
				return
			end
			-- VSCode's "Publish Branch"
			args = { "push", "-u", remote, st.branch }
		end
	elseif kind == "pull" then
		args = { "pull" }
	else
		args = { "fetch", "--all", "--prune" }
	end
	local label = ({ push = "Pushing…", pull = "Pulling…", fetch = "Fetching…" })[kind]
	op(label, function(done)
		git.run(args, { cwd = state.root }, function(ok, out, err)
			if ok then
				notify(vim.trim(label:gsub("…", "") .. " done"))
			end
			done(ok, out, err)
		end)
	end)
end

function M.push()
	remote_op("push")
end
function M.pull()
	remote_op("pull")
end
function M.fetch()
	remote_op("fetch")
end

function M.checkout()
	local ok, builtin = pcall(require, "telescope.builtin")
	if ok then
		builtin.git_branches({ cwd = state.root })
	end
end

function M.init_repo()
	op("Initializing…", function(done)
		git.run({ "init" }, { cwd = vim.fn.getcwd() }, done)
	end)
end

function M.focus_message()
	local w = msg_win()
	if not w then
		M.panel:open()
		w = msg_win()
	end
	if w then
		api.nvim_set_current_win(w)
		vim.cmd("startinsert!")
	end
end

local function toggle_group(item)
	state.collapsed[item.group] = not state.collapsed[item.group]
	M.panel:render()
end

--- <CR> / double click: whatever makes sense for the line under the cursor.
function M.activate()
	local item = M.panel:item()
	if not item then
		return
	end
	if item.kind == "group" then
		toggle_group(item)
	elseif item.kind == "file" then
		M.open_diff()
	elseif item.kind == "buttons" then
		local col = api.nvim_win_get_cursor(0)[2]
		for _, b in ipairs(item.buttons) do
			if col >= b.s and col < b.e then
				return b.action()
			end
		end
	elseif item.kind == "branch" then
		M.checkout()
	elseif item.kind == "init" then
		M.init_repo()
	end
end

-- ─── render ─────────────────────────────────────────────────────────────────

local function render(_, r)
	if not state.root then
		r:blank()
		r:line({ { "  The folder currently open doesn't", "IdeMuted" } })
		r:line({ { "  have a git repository.", "IdeMuted" } })
		r:blank()
		r:line({ { "  ", nil }, { " Initialize Repository ", "IdeButton" } }, { kind = "init" })
		return
	end
	local st = state.status
	if not st then
		r:line({ { "  " .. (state.error and vim.trim(state.error) or "Loading…"), "IdeMuted" } })
		return
	end

	-- branch line
	local sync = ""
	if st.upstream then
		sync = (" ↑%d ↓%d"):format(st.ahead, st.behind)
	elseif not st.initial then
		sync = " (unpublished)"
	end
	r:line({ { "  ", "IdeMuted" }, { st.branch, "IdeTitle" }, { sync, "IdeMuted" } }, { kind = "branch" })

	-- buttons
	local staged_n = #st.staged
	local buttons = {
		{ text = staged_n > 0 and " ✓ Commit " or " ✓ Commit All ", hl = "IdeButton", action = M.commit },
		{ text = st.upstream and " ↑ Push " or " ↑ Publish ", hl = "IdeButtonAlt", action = M.push },
		{ text = " ↓ Pull ", hl = "IdeButtonAlt", action = M.pull },
		{ text = " ⟳ ", hl = "IdeButtonAlt", action = M.refresh },
	}
	local chunks, col, spans = { { "  " } }, 2, {}
	for _, b in ipairs(buttons) do
		chunks[#chunks + 1] = { b.text, b.hl }
		spans[#spans + 1] = { s = col, e = col + #b.text, action = b.action }
		col = col + #b.text
		chunks[#chunks + 1] = { " " }
		col = col + 1
	end
	r:line(chunks, { kind = "buttons", buttons = spans })
	if state.busy then
		r:line({ { "  " .. state.busy, "IdeModified" } })
	end
	r:blank()

	local any = false
	for _, g in ipairs(groups) do
		local entries = st[g.id]
		if #entries > 0 or (g.id == "changes" and not any) then
			any = any or #entries > 0
			local collapsed = state.collapsed[g.id]
			r:line(
				{ { collapsed and " ▸ " or " ▾ ", "IdeMuted" }, { g.title, "IdeSection" } },
				{ kind = "group", group = g.id },
				{ { " " .. #entries .. " ", "IdeButtonAlt" } }
			)
			if not collapsed then
				for _, e in ipairs(entries) do
					local name = vim.fn.fnamemodify(e.path, ":t")
					local dir = vim.fn.fnamemodify(e.path, ":h")
					dir = dir == "." and "" or dir
					local icon, icon_hl = icon_for(e.path)
					local name_hl = e.status == "D" and "IdeDeleted" or nil
					r:line({
						{ "     " },
						{ icon .. " ", icon_hl },
						{ name, name_hl },
						{ "  " .. dir, "IdeMuted" },
					}, { kind = "file", group = g.id, entry = e }, { { e.status .. " ", status_hl[e.status] or "IdeMuted" } })
				end
			end
		end
	end
	if not any and #st.staged == 0 then
		r:line({ { "     No changes", "IdeMuted" } })
	end
	r:blank()
	r:line({ { "  ? keys", "IdeMuted" } })
end

local help_rows = {
	{ "<CR> / 2×click", "open diff / toggle section / press button" },
	{ "e", "open file" },
	{ "s / u / -", "stage / unstage / toggle (file or section)" },
	{ "S / U", "stage all / unstage all" },
	{ "X", "discard changes (file or section)" },
	{ "c", "write commit message" },
	{ "C / A", "commit / amend last commit" },
	{ "p / P / f", "push / pull / fetch" },
	{ "b", "switch branch" },
	{ "r", "refresh" },
	{ "q", "close" },
	{ "", "" },
	{ "message box", "<C-s> commit, <Esc> back to list" },
	{ "diff view", "]c [c next/prev change, q close" },
	{ "in any file", "]h [h hunks, <leader>gs stage hunk, <leader>gr revert hunk" },
}

M.panel = view.panel({
	name = "scm",
	filetype = "ide_scm",
	title = "Source Control",
	width = 42,
	render = render,
	setup_buf = function(p)
		p:map("<CR>", M.activate, "activate")
		p:map("o", M.activate, "activate")
		p:map("<2-LeftMouse>", M.activate, "activate")
		p:map("<Tab>", function()
			local item = p:item()
			if item and item.kind == "group" then
				toggle_group(item)
			end
		end, "toggle section")
		p:map("e", M.open_file, "open file")
		p:map("s", M.stage, "stage")
		p:map("u", M.unstage, "unstage")
		p:map("-", M.toggle_stage, "toggle stage")
		p:map("S", M.stage_all, "stage all")
		p:map("U", M.unstage_all, "unstage all")
		p:map("X", M.discard, "discard")
		p:map("c", M.focus_message, "commit message")
		p:map("C", function()
			M.commit()
		end, "commit")
		p:map("A", function()
			M.commit({ amend = true })
		end, "amend")
		p:map("p", M.push, "push")
		p:map("P", M.pull, "pull")
		p:map("f", M.fetch, "fetch")
		p:map("b", M.checkout, "switch branch")
		p:map("r", M.refresh, "refresh")
		p:map("q", function()
			p:close()
		end, "close")
		p:map("?", function()
			view.help("Source Control", help_rows)
		end, "help")
	end,
	on_open = function(_, win)
		-- commit message box above the list
		api.nvim_win_call(win, function()
			vim.cmd("aboveleft 4split")
			local mw = api.nvim_get_current_win()
			api.nvim_win_set_buf(mw, msg_buffer())
			vim.w[mw].ide_panel = "scm_msg"
			view.set_win_opts(mw, {
				wrap = true,
				cursorline = false,
				winfixheight = true,
				winbar = "%#IdeTitle#  SOURCE CONTROL",
			})
		end)
		vim.wo[win].winbar = "%#IdeMuted#  CHANGES"
		update_placeholder()
		M.refresh()
	end,
	on_close = function()
		local mw = msg_win()
		if mw and #api.nvim_tabpage_list_wins(0) > 1 then
			pcall(api.nvim_win_close, mw, true)
		end
	end,
})

function M.toggle()
	M.panel:toggle()
end

function M.setup()
	local group = api.nvim_create_augroup("ide_scm", { clear = true })
	api.nvim_create_autocmd({ "BufWritePost", "FocusGained", "ShellCmdPost", "TermLeave", "DirChanged" }, {
		group = group,
		callback = refresh_soon,
	})
	api.nvim_create_autocmd("User", {
		group = group,
		pattern = "GitSignsUpdate",
		callback = refresh_soon,
	})
	-- Closing the list window by hand (`:q`) also closes the message box.
	api.nvim_create_autocmd("WinClosed", {
		group = group,
		callback = function(args)
			local w = tonumber(args.match)
			if w and vim.w[w].ide_panel == "scm" then
				-- Only the message box of the tab the list was closed in. (Closing a
				-- diff tab closes its list too; the current tab's box must stay.)
				local tab = api.nvim_win_get_tabpage(w)
				vim.schedule(function()
					if not api.nvim_tabpage_is_valid(tab) then
						return -- the whole tab is gone, and its box with it
					end
					local wins = api.nvim_tabpage_list_wins(tab)
					for _, mw in ipairs(wins) do
						if vim.w[mw].ide_panel == "scm_msg" and #wins > 1 then
							pcall(api.nvim_win_close, mw, true)
						end
					end
				end)
			end
		end,
	})

	api.nvim_create_user_command("IdeScm", M.toggle, { desc = "Toggle the Source Control sidebar" })
	api.nvim_create_user_command("IdeDiffClose", function()
		require("ide.scm.diff").close()
	end, { desc = "Close the diff tab" })

	vim.keymap.set("n", "<leader>gg", M.toggle, { desc = "git source control panel" })
	vim.keymap.set("n", "<leader>gd", function()
		-- "Open Changes" for the current file
		local file = api.nvim_buf_get_name(0)
		local root = git.root(vim.fn.fnamemodify(file, ":h"))
		if not root or file == "" then
			return notify("Not a file in a git repository", vim.log.levels.WARN)
		end
		state.root = root
		local rel = file:sub(#root + 2)
		require("ide.scm.diff").open(root, { path = rel, status = "M" }, "changes")
	end, { desc = "git diff current file" })
end

M.state = state
return M
