-- Launch configurations, VSCode-style.
--
-- Sources (via nvim-dap's providers, so the same list `:DapContinue` sees):
--   * dap.configurations[filetype]       -- lua/plugins/nvim/dap.lua
--   * ./.vscode/launch.json              -- the SAME file VSCode uses
local M = {}

M.selected = nil ---@type string? name of the config shown in the panel / used by F5

---@param bufnr? integer editor buffer whose filetype selects dap.configurations
---@return { config: table, source: string }[]
function M.list(bufnr)
	local dap = require("dap")
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local out, seen = {}, {}
	local keys = vim.tbl_keys(dap.providers.configs)
	table.sort(keys)
	for _, key in ipairs(keys) do
		local ok, configs = pcall(dap.providers.configs[key], bufnr)
		if ok and type(configs) == "table" then
			for _, c in ipairs(configs) do
				local id = (c.name or "?") .. "\0" .. (c.type or "")
				if not seen[id] then
					seen[id] = true
					out[#out + 1] = { config = c, source = key == "dap.launch.json" and "launch.json" or "nvim" }
				end
			end
		end
	end
	return out
end

function M.run(config)
	M.selected = config.name
	require("dap").run(config)
end

--- Pick a configuration (telescope if available) and run it.
function M.pick(bufnr)
	local items = M.list(bufnr)
	if #items == 0 then
		vim.notify(
			"No debug configuration for this file type.\nRun :IdeLaunchJson to create .vscode/launch.json",
			vim.log.levels.WARN,
			{ title = "Run and Debug" }
		)
		return
	end
	if #items == 1 then
		return M.run(items[1].config)
	end
	local ok = pcall(require, "telescope.pickers")
	if not ok then
		return vim.ui.select(items, {
			prompt = "Select debug configuration",
			format_item = function(i)
				return i.config.name .. "  (" .. i.source .. ")"
			end,
		}, function(i)
			if i then
				M.run(i.config)
			end
		end)
	end
	local pickers = require("telescope.pickers")
	local finders = require("telescope.finders")
	local conf = require("telescope.config").values
	local actions = require("telescope.actions")
	local action_state = require("telescope.actions.state")
	pickers
		.new(require("telescope.themes").get_dropdown({}), {
			prompt_title = "Run and Debug",
			finder = finders.new_table({
				results = items,
				entry_maker = function(i)
					local text = ("%s  [%s · %s]"):format(i.config.name, i.config.request or "?", i.source)
					return { value = i, display = text, ordinal = text }
				end,
			}),
			sorter = conf.generic_sorter({}),
			attach_mappings = function(prompt_bufnr)
				actions.select_default:replace(function()
					local entry = action_state.get_selected_entry()
					actions.close(prompt_bufnr)
					if entry then
						M.run(entry.value.config)
					end
				end)
				return true
			end,
		})
		:find()
end

--- F5 with no session: run the selected config, or ask.
function M.start(bufnr)
	if M.selected then
		for _, i in ipairs(M.list(bufnr)) do
			if i.config.name == M.selected then
				return M.run(i.config)
			end
		end
	end
	M.pick(bufnr)
end

local template = [[
{
  // Shared with VSCode: both editors read this file.
  // Use IntelliSense in VSCode, or :h dap-launch.json in Neovim.
  "version": "0.2.0",
  "configurations": [
    {
      "type": "pwa-node",
      "request": "launch",
      "name": "Launch Program",
      "program": "${file}",
      "cwd": "${workspaceFolder}",
      "skipFiles": ["<node_internals>/**"]
    },
    {
      "type": "pwa-node",
      "request": "attach",
      "name": "Attach to Process",
      "processId": "${command:pickProcess}",
      "skipFiles": ["<node_internals>/**"]
    }
  ]
}
]]

--- Open ./.vscode/launch.json, creating a VSCode-compatible one if missing.
function M.edit_launch_json()
	local dir = vim.fn.getcwd() .. "/.vscode"
	local file = dir .. "/launch.json"
	if not vim.uv.fs_stat(file) then
		vim.fn.mkdir(dir, "p")
		vim.fn.writefile(vim.split(template, "\n"), file)
	end
	vim.api.nvim_set_current_win(require("ide.view").editor_win())
	vim.cmd("edit " .. vim.fn.fnameescape(file))
end

return M
