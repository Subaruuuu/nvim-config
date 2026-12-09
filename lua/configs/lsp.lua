-- LSP helpers used by lua/plugins/lsp.lua.
local M = {}

--- Jump to one location item (from vim.lsp.util.locations_to_items),
--- recording the jump so <C-o> comes back.
local function jump(item)
	vim.cmd("normal! m'")
	local buf = item.bufnr or vim.fn.bufadd(item.filename)
	vim.bo[buf].buflisted = true
	vim.api.nvim_win_set_buf(0, buf)
	vim.api.nvim_win_set_cursor(0, { item.lnum, math.max((item.col or 1) - 1, 0) })
	vim.cmd("normal! zv")
end

--- `on_list` for vim.lsp.buf.definition & co. Neovim's default puts every
--- result in the quickfix window ("LSP locations") as soon as there is more
--- than one -- including the same spot reported twice (e.g. by two servers).
--- Like VSCode: one distinct location -> jump; several -> a telescope picker
--- that closes after choosing.
function M.on_list(opts)
	local items, seen = {}, {}
	for _, it in ipairs(opts.items or {}) do
		local key = (it.filename or it.bufnr or "") .. ":" .. it.lnum
		if not seen[key] then
			seen[key] = true
			items[#items + 1] = it
		end
	end

	if #items == 0 then
		vim.notify("No locations found", vim.log.levels.INFO)
	elseif #items == 1 then
		jump(items[1])
	else
		vim.fn.setqflist({}, " ", { title = opts.title, items = items })
		local ok, builtin = pcall(require, "telescope.builtin")
		if ok then
			builtin.quickfix({ prompt_title = opts.title })
		else
			vim.cmd("botright copen")
		end
	end
end

function M.definition()
	vim.lsp.buf.definition({ on_list = M.on_list })
end

function M.type_definition()
	vim.lsp.buf.type_definition({ on_list = M.on_list })
end

function M.declaration()
	vim.lsp.buf.declaration({ on_list = M.on_list })
end

return M
