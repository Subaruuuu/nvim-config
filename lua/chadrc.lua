-- NvChad UI config. Same structure as nvconfig.lua:
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Terminal Neovim only -- never loaded under VSCode.

---@type ChadrcConfig
local M = {}

M.base46 = {
	-- Replaces folke/tokyonight.nvim (style "moon", transparent).
	theme = "tokyonight",
	transparency = true,
	theme_toggle = { "tokyonight", "one_light" },

	hl_add = {
		-- IDE layer (lua/ide): sidebar section headers, toolbar, etc.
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

M.ui = {
	statusline = { theme = "vscode_colored" },
	tabufline = {
		lazyload = false,
	},
}

-- Replaces goolord/alpha-nvim (same header and buttons as before).
M.nvdash = {
	load_on_startup = true,
	header = {
		"                      *((##*                                                      ",
		"                  /###%%#%&&&%,                           .%((//(/.              ",
		"                  #%%&&&&@@@@@@@*                        #%#&%@&%%##%%            ",
		"                 &&&@@@@@@@@@@@@@   .**(/(,*,/,*,       &@@@@@@@@@&&%%%*          ",
		"                 @@@@@@@@@@&@*                         %@@@@@@@@@@@@&&&&          ",
		"                  @@@@%/,               ,                 /@&%@@@@@@@&&&*         ",
		"                   &@,                 .                      /%@@@@@@@&.         ",
		"                .(..                  ,                         *#@@@@@#          ",
		"              .(                                                 .@@@@*           ",
		"              #                                                    (              ",
		"             ,             *%@%             .@@@@&*                 ,             ",
		"          *            /@@@@@@&            @@@@@@@@&                .*           ",
		"          ,            @@@@@@@@,   ...  .   .@@@@@@@@@                 /          ",
		"          /           @@@@@@/                  *&@@@@@&                           ",
		"         /           ,@&@@@.    %@@@@@@@@@,     .#@@@&&                 ,         ",
		"         #            (%%%/    *@@@@@@@@@%*      *&%#(*                 /         ",
		"         *        .     .           /                   , .,.                     ",
		"          .                /                     *                      *         ",
		"          *                #.    ./%,%/.      ,%                       /..        ",
		"          .,                                                        ,,*  *        ",
		"            %*                                 (%%#%%(,          *&*..    ,       ",
		"           ,/**#@%,**         ........ ...    #&&&@&&&%%%&(,#@@@@@&##%(%%#,,.     ",
		"          .%@@@@@@@@@@@@@@@@@@@@@@@&@@@@@@@@@(@@@@@@&&@@%&%%&&&#@@@@@@@@&&&%(,    ",
		"          (%@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@.@@@@@@@@@@@@@@@&&%&@%&@@@@@@@@@%#,   ",
		"        *&@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@/@@@@@@@@@@@@@@@@@@@@&%&&*&@@@@@@&&#.  ",
		"        &@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@/@@@@@@@@@@@@@@@@@@@@@&@@@&&(@@@@@@&%* ",
		"      .#@@@@@@@@@@@@@@@@@@@@@@@@@@@&@@@%@@@(@@@@@@@@@@@@@@@@@@@@@@@@@&@@@@##@@@@#.",
		"      /@@@@@@@@@@@%%&%@&##%&#%/(@(&#%%###%&%@/@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@&/",
		"     @@@@@@@@@@%((/((**,.,,,,*,,.,*.*.,*,,,,.. @@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@/",
		"    .@@@@@@@@@/.*   .                           @@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@(",
		"",
	},

	buttons = {
		{ txt = "  New file", keys = "n", cmd = "ene | startinsert" },
		{ txt = "  Find file", keys = "f", cmd = "Telescope find_files" },
		{ txt = "  Find text", keys = "t", cmd = "Telescope live_grep" },
		{ txt = "  BookMarks", keys = "m", cmd = "Telescope marks" },
		{ txt = "  Extensions", keys = "e", cmd = "e " .. vim.fn.stdpath("config") .. "/lua/plugins" },
		{ txt = "  Recently used files", keys = "r", cmd = "Telescope oldfiles" },
		{ txt = "  Configuration", keys = "c", cmd = "e " .. vim.fn.stdpath("config") .. "/lua/settings/init.lua" },
		{ txt = "  Source Control", keys = "g", cmd = "IdeScm" },
		{ txt = "  Run and Debug", keys = "d", cmd = "IdeDebug" },
		{ txt = "  Quit Neovim", keys = "q", cmd = "qa" },

		{ txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
		{
			txt = function()
				local stats = require("lazy").stats()
				return "  ibearsNeovim loaded " .. stats.loaded .. "/" .. stats.count .. " plugins"
			end,
			hl = "NvDashFooter",
			no_gap = true,
			content = "fit",
		},
		{ txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
	},
}

return M
