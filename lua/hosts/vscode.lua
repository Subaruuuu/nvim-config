-- Keymaps that only apply when running inside VSCode via vscode-neovim
-- (loaded from init.lua after lua/common/options.lua and lua/common/mappings.lua).
-- Anything VSCode already owns (rendering, file tree, search, LSP UI) is delegated
-- back to VSCode through `vscode.action`, so the terminal muscle memory still works.

local vscode = require("vscode")
local map = vim.keymap.set

-- has conflict with "accelerated-jk"
-- map({ "n", "x" }, "j", "v:count == 0 and 'gj' or 'j'", { desc = "Down", expr = true, silent = true })
-- map({ "n", "x" }, "k", "v:count == 0 and 'gk' or 'k'", { desc = "Up", expr = true, silent = true })

-- Buffer / editor navigation --
map("n", "<S-h>", function() vscode.action("workbench.action.previousEditor") end)
map("n", "<S-l>", function() vscode.action("workbench.action.nextEditor") end)
map("n", "<leader>bc", function() vscode.action("workbench.action.closeActiveEditor") end)

-- Mirror the terminal keymaps onto their VSCode equivalents --
map("n", "<leader>e", function() vscode.action("workbench.view.explorer") end)
map("n", "<leader>ff", function() vscode.action("workbench.action.quickOpen") end)
map("n", "<leader>fg", function() vscode.action("workbench.action.findInFiles") end)
map("n", "<leader>rn", function() vscode.action("editor.action.rename") end)
map("n", "<leader>ca", function() vscode.action("editor.action.quickFix") end)

-- Same keys as the terminal IDE layer (lua/ide), mapped to VSCode's own views --
-- Source Control
map("n", "<leader>gg", function() vscode.action("workbench.view.scm") end)
map("n", "<leader>gd", function() vscode.action("git.openChange") end)
map({ "n", "x" }, "<leader>gs", function() vscode.action("git.stageSelectedRanges") end)
map({ "n", "x" }, "<leader>gr", function() vscode.action("git.revertSelectedRanges") end)
map("n", "<leader>gp", function() vscode.action("editor.action.dirtydiff.next") end)
map("n", "]h", function() vscode.action("workbench.action.editor.nextChange") end)
map("n", "[h", function() vscode.action("workbench.action.editor.previousChange") end)
-- Run and Debug (F5/F9/F10/F11 already reach VSCode directly)
map("n", "<leader>dd", function() vscode.action("workbench.view.debug") end)
map("n", "<leader>db", function() vscode.action("editor.debug.action.toggleBreakpoint") end)
map("n", "<leader>dc", function() vscode.action("editor.debug.action.conditionalBreakpoint") end)
map("n", "<leader>dw", function() vscode.action("editor.debug.action.selectionToWatch") end)
map("n", "<leader>dC", function() vscode.action("editor.debug.action.runToCursor") end)
map("n", "<leader>dt", function() vscode.action("extension.js-debug.createDebuggerTerminal") end)
