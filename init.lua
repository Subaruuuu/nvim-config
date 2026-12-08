vim.loader.enable()

vim.g.mapleader = " "

-- bootstrap lazy and all plugins
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

-- ─────────────────────────────────────────────────────────────────────────────
-- VSCode (vscode-neovim): no NvChad, no UI, no IDE layer -- VSCode renders,
-- debugs and does source control itself. Only the shared options/keymaps,
-- the VSCode keymaps and the shared plugins (lua/common/plugins/) load.
-- ─────────────────────────────────────────────────────────────────────────────
if vim.g.vscode then
  require "common.options"
  require "common.mappings"
  require "hosts.vscode"
  require("lazy").setup({ { import = "common.plugins" } }, lazy_config)
  return
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Terminal Neovim: the NvChad starter (github.com/NvChad/starter) plus
--   lua/common/plugins/  plugins shared with VSCode (flash, treesitter, mini.*)
--   lua/plugins/         terminal plugins, merged over NvChad's own specs
--   lua/ide/             VSCode-like Source Control / Run and Debug sidebars
-- ─────────────────────────────────────────────────────────────────────────────

vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"

-- load plugins
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "common.plugins" },
  { import = "plugins" },
}, lazy_config)

-- base46 compiles the theme into a cache on install and when chadrc.lua is
-- saved inside nvim. Changing chadrc.lua any other way (git checkout/pull, another
-- editor) leaves the old theme cached, so rebuild when chadrc.lua is newer.
do
  local cache = vim.uv.fs_stat(vim.g.base46_cache .. "defaults")
  local chadrc = vim.uv.fs_stat(vim.fn.stdpath "config" .. "/lua/chadrc.lua")
  if cache and chadrc and chadrc.mtime.sec > cache.mtime.sec then
    pcall(function()
      require("base46").load_all_highlights()
    end)
  end
end

-- load theme
for _, name in ipairs { "defaults", "statusline" } do
  local file = vim.g.base46_cache .. name
  if vim.uv.fs_stat(file) then
    dofile(file)
  end
end

require "options"
require "autocmds"

require("ide").setup()

vim.schedule(function()
  require "mappings"
end)
