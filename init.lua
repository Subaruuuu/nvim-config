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
-- saved inside nvim. Changing chadrc.lua or lua/themes/*.lua any other way
-- (git checkout/pull, another editor) would leave the old theme cached, so the
-- cache carries a stamp of what it was built from and is rebuilt when that changes.
do
  local config = vim.fn.stdpath "config"
  local parts = { config }
  for _, f in ipairs(vim.list_extend({ config .. "/lua/chadrc.lua" }, vim.fn.glob(config .. "/lua/themes/*.lua", true, true))) do
    local st = vim.uv.fs_stat(f)
    parts[#parts + 1] = f .. "@" .. (st and (st.mtime.sec .. "." .. st.mtime.nsec) or "-")
  end
  local stamp = table.concat(parts, "\n")
  local stamp_file = vim.g.base46_cache .. ".stamp"
  local built = vim.uv.fs_stat(vim.g.base46_cache .. "defaults")
  local old = vim.uv.fs_stat(stamp_file) and table.concat(vim.fn.readfile(stamp_file), "\n") or nil
  if built and old ~= stamp then
    local ok = pcall(function()
      require("base46").load_all_highlights()
    end)
    if ok then
      vim.fn.writefile(vim.split(stamp, "\n"), stamp_file)
    end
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
