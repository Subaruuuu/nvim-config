require "nvchad.options"

-- add yours here!

-- Options shared with VSCode (tabstop=4, updatetime=50, swapfile off, ...).
require "common.options"

-- Terminal-only options. They override NvChad's defaults on purpose
-- (NvChad: relativenumber off, cursorlineopt=number, wrap off).
local option = vim.opt

-- Appearance --
option.showmode = false
option.number = true
option.relativenumber = true
option.cursorline = true
option.termguicolors = true
option.signcolumn = "yes"
option.title = true
option.wrap = true

-- Windows & command line --
option.splitright = true
option.wildmenu = true
option.completeopt = { "menuone", "noselect" }

-- Misc --
option.mouse = "a"
option.exrc = true

-- Clipboard: NvChad sets clipboard=unnamedplus, so every y/d/x also goes to the
-- system clipboard. To go back to "only <leader>y uses the system clipboard":
-- option.clipboard = ""
