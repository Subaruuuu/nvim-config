-- Thin async wrapper around the git CLI for the Source Control panel.
local M = {}

---@param args string[]
---@param opts? { cwd?: string, stdin?: string }
---@param cb fun(ok: boolean, stdout: string, stderr: string)
function M.run(args, opts, cb)
	opts = opts or {}
	local cmd = vim.list_extend({ "git", "-c", "core.quotepath=false" }, args)
	local ok, err = pcall(vim.system, cmd, { cwd = opts.cwd, text = true, stdin = opts.stdin }, function(res)
		vim.schedule(function()
			cb(res.code == 0, res.stdout or "", res.stderr or "")
		end)
	end)
	if not ok then
		vim.schedule(function()
			cb(false, "", tostring(err))
		end)
	end
end

---@return boolean ok, string stdout, string stderr
function M.run_sync(args, cwd)
	local cmd = vim.list_extend({ "git", "-c", "core.quotepath=false" }, args)
	local ok, res = pcall(function()
		return vim.system(cmd, { cwd = cwd, text = true }):wait()
	end)
	if not ok then
		return false, "", tostring(res)
	end
	return res.code == 0, res.stdout or "", res.stderr or ""
end

--- Repository root for `dir` (default: cwd), or nil.
function M.root(dir)
	local ok, out = M.run_sync({ "rev-parse", "--show-toplevel" }, dir or vim.fn.getcwd())
	if ok then
		return vim.trim(out)
	end
end

local function is_conflict(x, y)
	return x == "U" or y == "U" or (x == "A" and y == "A") or (x == "D" and y == "D")
end

---@class ide.git.Entry
---@field path string      path relative to the repo root
---@field orig? string     original path for renames/copies
---@field status string    VSCode-style letter: M A D R C U(ntracked) !(conflict) T
---@field untracked? boolean

---@class ide.git.Status
---@field branch string
---@field upstream? string
---@field ahead integer
---@field behind integer
---@field initial boolean   no commits yet
---@field merge ide.git.Entry[]
---@field staged ide.git.Entry[]
---@field changes ide.git.Entry[]

--- `git status` parsed into the three VSCode groups.
---@param cb fun(st?: ide.git.Status, err?: string)
function M.status(root, cb)
	M.run(
		{ "--no-optional-locks", "status", "--porcelain=v1", "-z", "--branch", "--untracked-files=all" },
		{ cwd = root },
		function(ok, out, err)
			if not ok then
				return cb(nil, err)
			end
			---@type ide.git.Status
			local st = { branch = "?", ahead = 0, behind = 0, initial = false, merge = {}, staged = {}, changes = {} }
			local parts = vim.split(out, "\0", { plain = true })
			local i = 1
			while i <= #parts do
				local p = parts[i]
				if p:sub(1, 3) == "## " then
					local b = p:sub(4)
					if b:match("^No commits yet on ") then
						st.branch = b:gsub("^No commits yet on ", "")
						st.initial = true
					elseif b:match("^HEAD %(no branch%)") then
						st.branch = "HEAD (detached)"
					else
						local head, upstream = b:match("^(.-)%.%.%.(%S+)")
						st.branch = head or b:match("^(%S+)") or b
						st.upstream = upstream
						st.ahead = tonumber(b:match("ahead (%d+)")) or 0
						st.behind = tonumber(b:match("behind (%d+)")) or 0
					end
				elseif #p >= 4 then
					local x, y, path = p:sub(1, 1), p:sub(2, 2), p:sub(4)
					local orig
					if x == "R" or x == "C" then
						orig = parts[i + 1]
						i = i + 1
					end
					if is_conflict(x, y) then
						table.insert(st.merge, { path = path, status = "!" })
					elseif x == "?" then
						table.insert(st.changes, { path = path, status = "U", untracked = true })
					elseif x ~= "!" then
						if x ~= " " then
							table.insert(st.staged, { path = path, orig = orig, status = x })
						end
						if y ~= " " then
							table.insert(st.changes, { path = path, status = y })
						end
					end
				end
				i = i + 1
			end
			local by_path = function(a, b)
				return a.path < b.path
			end
			table.sort(st.merge, by_path)
			table.sort(st.staged, by_path)
			table.sort(st.changes, by_path)
			cb(st)
		end
	)
end

---@param paths string[]
function M.stage(root, paths, cb)
	M.run(vim.list_extend({ "add", "-A", "--" }, paths), { cwd = root }, cb)
end

---@param initial boolean repo has no HEAD yet
function M.unstage(root, paths, initial, cb)
	if initial then
		M.run(vim.list_extend({ "rm", "--cached", "-r", "-q", "--" }, paths), { cwd = root }, cb)
	else
		M.run(vim.list_extend({ "restore", "--staged", "--" }, paths), { cwd = root }, cb)
	end
end

--- Discard working-tree changes. Untracked files are deleted (VSCode does the same).
---@param entries ide.git.Entry[]
function M.discard(root, entries, cb)
	local tracked, untracked = {}, {}
	for _, e in ipairs(entries) do
		table.insert(e.untracked and untracked or tracked, e.path)
	end
	local function clean()
		if #untracked == 0 then
			return cb(true, "", "")
		end
		M.run(vim.list_extend({ "clean", "-f", "-q", "--" }, untracked), { cwd = root }, cb)
	end
	if #tracked == 0 then
		return clean()
	end
	M.run(vim.list_extend({ "restore", "--worktree", "--" }, tracked), { cwd = root }, function(ok, out, err)
		if not ok then
			return cb(ok, out, err)
		end
		clean()
	end)
end

---@param opts { amend?: boolean }
function M.commit(root, message, opts, cb)
	local args = { "commit" }
	if opts.amend then
		table.insert(args, "--amend")
	end
	if message == "" then
		table.insert(args, "--no-edit")
		return M.run(args, { cwd = root }, cb)
	end
	vim.list_extend(args, { "--cleanup=strip", "-F", "-" })
	M.run(args, { cwd = root, stdin = message }, cb)
end

--- Contents of `rev:path` ("" rev = the index). Missing file -> empty list.
---@return string[]
function M.show(root, rev, path)
	local ok, out = M.run_sync({ "show", rev .. ":" .. path }, root)
	if not ok then
		return {}
	end
	local lines = vim.split(out, "\n", { plain = true })
	if lines[#lines] == "" then
		table.remove(lines)
	end
	return lines
end

--- First remote name, or nil when the repo has none.
function M.default_remote(root)
	local ok, out = M.run_sync({ "remote" }, root)
	if ok then
		local first = vim.split(vim.trim(out), "\n")[1]
		if first and first ~= "" then
			return first
		end
	end
end

return M
