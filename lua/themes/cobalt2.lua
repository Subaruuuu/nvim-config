-- base46 theme inspired by Wes Bos' Cobalt2 (https://github.com/wesbos/cobalt2-vscode).
-- Colours approximated from the VSCode theme: deep blue background, orange
-- keywords, yellow functions, light green strings, pink numbers, cyan
-- properties, bright blue italic comments.
--
-- Any file in lua/themes/ is a NvChad theme: it shows up in <leader>th and can
-- be set as `theme = "cobalt2"` in lua/chadrc.lua.

local M = {}

M.base_30 = {
  white = "#e1efff",
  darker_black = "#15232d", -- sidebars (nvim-tree, IDE panels)
  black = "#193549", -- editor background
  black2 = "#1b3a50",
  one_bg = "#1f4662", -- current line
  one_bg2 = "#234e6d",
  one_bg3 = "#2a5878",
  grey = "#3b5d78",
  grey_fg = "#4f7392",
  grey_fg2 = "#5a7fa0",
  light_grey = "#6688a8",
  red = "#ff628c",
  baby_pink = "#ff9ab5",
  pink = "#fb94ff",
  line = "#122738", -- window separators
  green = "#a5ff90",
  vibrant_green = "#3ad900",
  nord_blue = "#1478db",
  blue = "#0088ff",
  yellow = "#ffc600",
  sun = "#ffee80",
  purple = "#fb94ff",
  dark_purple = "#e270e6",
  teal = "#80ffbb",
  orange = "#ff9d00",
  cyan = "#9effff",
  statusline_bg = "#15232d",
  lightbg = "#1f4662",
  pmenu_bg = "#ffc600",
  folder_bg = "#ffc600",
}

M.base_16 = {
  base00 = "#193549", -- background
  base01 = "#1f4662",
  base02 = "#0050a4", -- selection
  base03 = "#3b5d78",
  base04 = "#4f7392",
  base05 = "#e1efff", -- text, variables
  base06 = "#eef6ff",
  base07 = "#ffffff",
  base08 = "#9effff", -- properties, parameters, tag attributes
  base09 = "#ff628c", -- numbers, constants
  base0A = "#ffc600", -- types, tags, attributes
  base0B = "#a5ff90", -- strings
  base0C = "#80ffbb", -- regex, escapes, constructors
  base0D = "#ffc600", -- functions
  base0E = "#ff9d00", -- keywords
  base0F = "#e1efff", -- punctuation
}

M.polish_hl = {
  defaults = {
    Comment = { fg = "#0088ff", italic = true },
    Visual = { bg = "#0050a4" },
    CursorLine = { bg = "#1f4662" },
    WinSeparator = { fg = "#2a5878" }, -- same line between editor splits
  },
  -- Sidebars (nvim-tree, and the Source Control / Run and Debug panels, which
  -- borrow nvim-tree's groups) share the editor background instead of NvChad's
  -- darker one, so a visible separator line marks the edge. To go back to the
  -- darker sidebar, delete this `nvimtree` table and the WinSeparator line above.
  nvimtree = {
    NvimTreeNormal = { bg = "#193549" },
    NvimTreeNormalNC = { bg = "#193549" },
    NvimTreeEndOfBuffer = { fg = "#193549" },
    NvimTreeWinSeparator = { fg = "#2a5878", bg = "#193549" },
    NvimTreeCursorLine = { bg = "#1f4662" },
  },
  syntax = {
    Comment = { fg = "#0088ff", italic = true },
  },
  treesitter = {
    ["@comment"] = { fg = "#0088ff", italic = true },
    ["@variable.builtin"] = { fg = "#fb94ff" }, -- this / self
    ["@type"] = { fg = "#80ffbb" },
    ["@type.builtin"] = { fg = "#80ffbb" },
    ["@operator"] = { fg = "#ff9d00" },
    ["@keyword.repeat"] = { fg = "#ff9d00" },
    ["@keyword.storage"] = { fg = "#ff9d00" },
    ["@tag"] = { fg = "#9effff" },
    ["@tag.attribute"] = { fg = "#ffc600" },
    ["@constructor"] = { fg = "#ffc600" },
    ["@punctuation.bracket"] = { fg = "#e1efff" },
  },
}

M.type = "dark"

M = require("base46").override_theme(M, "cobalt2")

return M
