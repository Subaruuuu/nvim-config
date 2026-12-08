-- Options shared by both hosts (terminal Neovim and VSCode + vscode-neovim).
-- Terminal-only options: lua/options.lua. Loaded under VSCode by lua/hosts/vscode.lua.

local option = vim.opt
local global = vim.g

-- Indentation --
option.tabstop = 4
option.shiftwidth = 4
option.expandtab = true
option.shiftround = true
option.autoindent = true
option.smartindent = true

-- Search --
option.hlsearch = false
option.ignorecase = true
option.smartcase = true

-- Files & history --
vim.opt_global.fileencoding = "utf-8" -- global only: the current buffer may be a nomodifiable one (e.g. lazy.nvim install window on first launch)
option.swapfile = false
option.backup = false
option.undofile = true
option.undodir = vim.fn.expand('$HOME/.local/share/nvim/undo')
option.autoread = true
option.updatetime = 50

-- Editing --
option.backspace = { "indent", "eol", "start" }

-- Global Settings --
global.mapleader = " "
