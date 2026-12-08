-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not (vim.uv or vim.loop).fs_stat(lazypath) then

local lazyrepo = "https://github.com/folke/lazy.nvim.git"

local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})

        vim.fn.getchar()

        os.exit(1)
    end
end

vim.opt.rtp:prepend(lazypath)

-- `mapleader` is already set in init.lua, which runs first.

-- Which host are we in? vscode-neovim sets `vim.g.vscode`, plain terminal nvim does not.
--   NvChad          -> terminal Neovim only (imported first, so our specs override it)
--   plugins/common/ -> loaded everywhere
--   plugins/nvim/   -> terminal Neovim only (LSP, cmp, DAP, telescope, IDE layer)
--   plugins/vscode/ -> VSCode only
local is_vscode = vim.g.vscode ~= nil

local spec = {}
if not is_vscode then
    table.insert(spec, {
        "NvChad/NvChad",
        lazy = false,
        branch = "v2.5",
        import = "nvchad.plugins",
    })
end
table.insert(spec, { import = "plugins.common" })
table.insert(spec, is_vscode and { import = "plugins.vscode" } or { import = "plugins.nvim" })

local plugins = {
    spec = spec,
    defaults = {
        -- Your plugins were written for eager loading; NvChad's own specs declare
        -- their own event/cmd triggers, so they stay lazy regardless of this.
        lazy = false,
        -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
        -- have outdated releases, which may break your Neovim install.
        version = false, -- always use the latest git commit
        -- version = "*", -- try installing the latest stable version for plugins that support semver
    },
    -- colorscheme that will be used when installing plugins.
    -- Under VSCode no colorscheme plugin is installed, so fall back to a builtin one.
    install = {
        colorscheme = is_vscode and { "habamax" } or { "nvchad" },
    },

    checker = {
        enabled = true,
        notify = false,
    }, -- automatically check for plugin updates
}

if not is_vscode then
    -- Same as the NvChad starter: icons for the :Lazy window and a few
    -- runtime plugins NvChad replaces (netrw -> nvim-tree, etc.).
    plugins.ui = {
        icons = {
            ft = "",
            lazy = "󰂠 ",
            loaded = "",
            not_loaded = "",
        },
    }
    plugins.performance = {
        rtp = {
            disabled_plugins = {
                "2html_plugin", "tohtml", "getscript", "getscriptPlugin", "gzip",
                "logipat", "netrw", "netrwPlugin", "netrwSettings", "netrwFileHandlers",
                "tar", "tarPlugin", "rrhelper", "spellfile_plugin", "vimball",
                "vimballPlugin", "zip", "zipPlugin", "tutor", "rplugin", "synmenu",
                "optwin", "compiler", "bugreport",
            },
        },
    }
end

-- Setup lazy.nvim
require("lazy").setup(plugins)
