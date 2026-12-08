-- NvChad now owns the statusline, the buffer line, the dashboard and the theme:
--   lualine.nvim      -> NvChad statusline   (chadrc.lua: M.ui.statusline)
--   bufferline.nvim   -> NvChad tabufline    (chadrc.lua: M.ui.tabufline)
--   alpha-nvim        -> NvChad nvdash       (chadrc.lua: M.nvdash, same header/buttons)
--   tokyonight.nvim   -> base46 "tokyonight" (chadrc.lua: M.base46)
return {
  -- editor 上方檔案的 directory 順序
    {
        "utilyre/barbecue.nvim",
        name = "barbecue",
        version = "*",
        dependencies = {
            "SmiteshP/nvim-navic",
            "nvim-tree/nvim-web-devicons",
        },
        opts = {
            -- "tokyonight" here meant barbecue's theme that reads tokyonight.nvim's
            -- palette, which is gone. "auto" follows the active (base46) highlights.
            theme = "auto",
        },
    },

  -- NvChad ships its own gitsigns spec (signs + base46 highlights); this table
  -- is merged on top of it.
    {
        "lewis6991/gitsigns.nvim",
        event = "VeryLazy",
        opts = {
            current_line_blame = true,
            current_line_blame_opts = {
                virt_text = true,
                virt_text_pos = 'eol', -- 'eol' | 'overlay' | 'right_align'
                delay = 1000,
                ignore_whitespace = false,
                virt_text_priority = 100,
                use_focus = true,
            },
            -- Hunk keymaps, the VSCode "gutter" actions. `<leader>g` is free in NvChad
            -- apart from `<leader>gt` (Telescope git_status).
            on_attach = function(bufnr)
                local gs = require("gitsigns")
                local function map(mode, lhs, rhs, desc)
                    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "git " .. desc })
                end
                map("n", "]h", function() gs.nav_hunk("next") end, "next hunk")
                map("n", "[h", function() gs.nav_hunk("prev") end, "prev hunk")
                map("n", "<leader>gs", gs.stage_hunk, "stage hunk")
                map("v", "<leader>gs", function()
                    gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
                end, "stage selected lines")
                map("n", "<leader>gr", gs.reset_hunk, "revert hunk")
                map("v", "<leader>gr", function()
                    gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
                end, "revert selected lines")
                map("n", "<leader>gS", gs.stage_buffer, "stage file")
                map("n", "<leader>gp", gs.preview_hunk, "peek hunk")
                map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "blame line")
            end,
        },
    },
    {
        "RRethy/vim-illuminate",
        event = "VeryLazy",
        config = function()
            require('illuminate').configure({
                filetypes_denylist = { "NvimTree", "ide_scm", "ide_debug", "dap-repl", "nvdash" },
            })
        end
    },
}
