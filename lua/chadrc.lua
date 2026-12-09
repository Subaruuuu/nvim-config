-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :(
-- Terminal Neovim only -- never loaded under VSCode.
--
-- Everything not set here is NvChad's default: statusline, tabufline, no
-- dashboard on startup (`:Nvdash` opens it), no transparency.

---@type ChadrcConfig
local M = {}

M.base46 = {
	-- lua/themes/cobalt2.lua (own theme). Switch any time with <leader>th.
	theme = "cobalt2",

	-- Per-theme fixes are added below (see `theme_fixes`).
	hl_override = {},

	-- extra base46 integrations to compile (rainbow-delimiters bracket colours)
	integrations = { "rainbowdelimiters" },

	hl_add = {
		-- Flash's backdrop links to Comment by default; keep it dim so labels
		-- still stand out now that comments are brighter.
		FlashBackdrop = { fg = "grey_fg" },
		-- flash.nvim links Label -> Substitute and Match -> Search, which are the
		-- same yellow in everblush, so a label was indistinguishable from the match
		-- it sits on. Pink label on a muted match keeps them apart.
		FlashLabel = { fg = "black", bg = "pink", bold = true },
		FlashMatch = { fg = "white", bg = "one_bg3" },

		-- Only used by the IDE layer (lua/ide): sidebar section headers, toolbar, etc.
		IdeTitle = { fg = "blue", bold = true },
		IdeSection = { fg = "white", bold = true },
		IdeMuted = { fg = "grey_fg" },
		IdeButton = { fg = "black", bg = "blue", bold = true },
		IdeButtonAlt = { fg = "white", bg = "one_bg3" },
		IdeAdded = { fg = "green" },
		IdeModified = { fg = "yellow" },
		IdeDeleted = { fg = "red" },
		IdeUntracked = { fg = "teal" },
		IdeConflict = { fg = "orange", bold = true },
		IdeCurrent = { fg = "yellow", bold = true },
		IdeToolbar = { bg = "one_bg2" },
		IdeToolbarIcon = { fg = "blue", bg = "one_bg2", bold = true },
		IdeToolbarStop = { fg = "red", bg = "one_bg2", bold = true },
		IdeToolbarGo = { fg = "green", bg = "one_bg2", bold = true },
	},
}

-- Highlight fixes that only make sense for one theme. hl_override applies to
-- every theme, so without this the everblush comment fix would also grey out
-- cobalt2's blue comments. (After switching themes with <leader>th, restart
-- nvim for these to follow.)
local theme_fixes = {
	-- everblush comments (grey_fg #464d50) are 2.0:1 against the background.
	-- #7a8285 is ~4.5:1: readable, still dimmer than code (5.9:1 and up).
	everblush = {
		Comment = { fg = "#7a8285" },
		["@comment"] = { fg = "#7a8285" },
	},
}
M.base46.hl_override = vim.tbl_extend("force", M.base46.hl_override, theme_fixes[M.base46.theme] or {})

return M
