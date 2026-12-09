-- base46 theme matching VSCode's Cobalt2 (https://github.com/wesbos/cobalt2-vscode).
-- Colours sampled from a VSCode screenshot of the theme:
--   editor #021a2e and sidebar #061a29 (both dark), current line #1f4662,
--   selected tree item #0d3a58, separators #15232d, comments #00b4ff,
--   const/if/calls #ffc600, strings #3ad900, `function` #fb94ff,
--   module/builtins #80ffbb, new/delete #ff9d00, identifiers #ffffff.
--
-- Any file in lua/themes/ is a NvChad theme: it shows up in <leader>th and can
-- be set as `theme = "cobalt2"` in lua/chadrc.lua.

local M = {}

M.base_30 = {
  white = "#ffffff",
  darker_black = "#061a29", -- sidebars (nvim-tree, IDE panels)
  black = "#021a2e", -- editor background
  black2 = "#0a2235",
  one_bg = "#0d2a40",
  one_bg2 = "#12324b",
  one_bg3 = "#1f4662",
  grey = "#2a4d66",
  grey_fg = "#3b6080",
  grey_fg2 = "#4a7090",
  light_grey = "#5a80a0",
  red = "#ff628c",
  baby_pink = "#ff9ab5",
  pink = "#fb94ff",
  line = "#15232d", -- window separators
  green = "#3ad900",
  vibrant_green = "#3ad900",
  nord_blue = "#0088ff",
  blue = "#00b4ff",
  yellow = "#ffc600",
  sun = "#ffee80",
  purple = "#fb94ff",
  dark_purple = "#e270e6",
  teal = "#80ffbb",
  orange = "#ff9d00",
  cyan = "#9effff",
  statusline_bg = "#122738",
  lightbg = "#1f4662",
  pmenu_bg = "#ffc600",
  folder_bg = "#ffc600",
}

M.base_16 = {
  base00 = "#021a2e", -- background
  base01 = "#0d2a40",
  base02 = "#0d3a58", -- selection
  base03 = "#2a4d66",
  base04 = "#3b6080",
  base05 = "#ffffff", -- identifiers
  base06 = "#e1efff",
  base07 = "#ffffff",
  base08 = "#ffffff", -- properties, parameters
  base09 = "#ff628c", -- numbers, constants
  base0A = "#ffc600", -- types, classes, tags
  base0B = "#3ad900", -- strings
  base0C = "#80ffbb", -- regex, escapes
  base0D = "#ffc600", -- functions, method calls
  base0E = "#ffc600", -- const / let / if / return
  base0F = "#e1efff", -- punctuation
}

M.polish_hl = {
  defaults = {
    Comment = { fg = "#00b4ff", italic = true },
    Visual = { bg = "#0d3a58" },
    CursorLine = { bg = "#1f4662" },
    WinSeparator = { fg = "#15232d" },
    IdeCrumb = { fg = "#888d91" }, -- breadcrumbs (lua/ide/breadcrumbs.lua), VSCode's colour
  },
  syntax = {
    Comment = { fg = "#00b4ff", italic = true },
  },
  nvimtree = {
    NvimTreeWinSeparator = { fg = "#15232d", bg = "#061a29" }, -- visible edge, like VSCode
    NvimTreeCursorLine = { bg = "#0d3a58" }, -- selected file
  },
  -- VSCode's default bracket pair colours (editorBracketHighlight.foreground1-3)
  rainbowdelimiters = {
    RainbowDelimiterYellow = { fg = "#ffd700" },
    RainbowDelimiterViolet = { fg = "#da70d6" },
    RainbowDelimiterBlue = { fg = "#179fff" },
  },
  treesitter = {
    ["@comment"] = { fg = "#00b4ff", italic = true },
    ["@keyword.function"] = { fg = "#fb94ff" }, -- function
    ["@keyword.operator"] = { fg = "#ff9d00" }, -- new, delete, typeof
    ["@keyword.exception"] = { fg = "#ff9d00" }, -- throw, try, catch
    ["@variable.builtin"] = { fg = "#80ffbb" }, -- module, exports, this
    ["@module.builtin"] = { fg = "#80ffbb" },
    ["@constant.builtin"] = { fg = "#ff628c" }, -- true, false, null
    ["@type"] = { fg = "#ffc600" },
    ["@constructor"] = { fg = "#ffc600" }, -- Map, Set, ...
    ["@operator"] = { fg = "#ffc600" }, -- = => +
    ["@tag"] = { fg = "#9effff" },
    ["@tag.attribute"] = { fg = "#ffc600" },
    ["@punctuation.bracket"] = { fg = "#e1efff" },
  },
}

M.type = "dark"

M = require("base46").override_theme(M, "cobalt2")

return M
