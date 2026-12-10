-- lazy.nvim options (same as the NvChad starter, plus a few of yours).
local is_vscode = vim.g.vscode ~= nil

local M = {
  -- Your plugin specs were written for eager loading (several set their keymaps
  -- inside `config`). NvChad's own specs declare event/cmd triggers, so they
  -- stay lazy regardless. The starter uses `lazy = true`.
  defaults = { lazy = false, version = false },

  -- Under VSCode no NvChad theme exists; use a builtin one while installing.
  install = { colorscheme = is_vscode and { "habamax" } or { "nvchad" } },

  -- check for plugin updates in the background, without notifications
  checker = { enabled = true, notify = false },
}

if not is_vscode then
  M.ui = {
    icons = {
      ft = "󰈔",
      lazy = "󰂠 ",
      loaded = "󰄳",
      not_loaded = "󰄰",
    },
  }

  -- The starter list minus "ftplugin", "syntax" and "matchit", which your
  -- filetype settings and `%` on HTML tags rely on.
  M.performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "tohtml",
        "getscript",
        "getscriptPlugin",
        "gzip",
        "logipat",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "tar",
        "tarPlugin",
        "rrhelper",
        "spellfile_plugin",
        "vimball",
        "vimballPlugin",
        "zip",
        "zipPlugin",
        "tutor",
        "rplugin",
        "synmenu",
        "optwin",
        "compiler",
        "bugreport",
      },
    },
  }
end

return M
