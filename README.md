## 🚀 Getting Started

- Make a backup of your current Neovim files:

  ```sh
  mv ~/.config/nvim ~/.config/nvim.bak
  mv ~/.local/share/nvim ~/.local/share/nvim.bak
  ```

  or

  ```sh
  # required
  mv ~/.config/nvim{,.bak}

  # optional but recommended
  mv ~/.local/share/nvim{,.bak}
  mv ~/.local/state/nvim{,.bak}
  mv ~/.cache/nvim{,.bak}
  ```

- Clone the starter

  ```sh
  # For pure nvim IDE purpose
  git clone https://github.com/Subaruuuu/nvim-config ~/.config/nvim

  # For "nvim + vscode" IDE purpose
  git clone -b nvim-for-vscode https://github.com/Subaruuuu/nvim-config ~/.config/nvim
  ```

- Remove the `.git` folder, so you can add it to your own repo later

  ```sh
  rm -rf ~/.config/nvim/.git
  ```

- Start Neovim!

  ```sh
  nvim
  ```

- Run `Lazy` and `mason` before playground
  ```lua
  :Lazy

  or

  :Mason
  ```

- If you want your config back
  ```sh
  rm -rf ~/.config/nvim
  mv ~/.config/nvim.bak ~/.config/nvim
  ```

## NOTE

This branch (`nvchad`) is the `unified` config rebuilt on top of
[NvChad v2.5](https://github.com/NvChad/NvChad), plus a VSCode-like IDE layer.
It still detects its host at startup -- no branch switching required.

| | terminal `nvim` | VSCode + [vscode-neovim](https://github.com/vscode-neovim/vscode-neovim) |
|---|---|---|
| detected by | `vim.g.vscode == nil` | `vim.g.vscode` is set |
| base | NvChad (`lua/chadrc.lua`) | none -- VSCode renders everything |
| plugins | NvChad + `lua/plugins/common/` + `lua/plugins/nvim/` | `lua/plugins/common/` + `lua/plugins/vscode/` |
| settings | `nvchad.options` -> `lua/settings/init.lua` + `nvim.lua` | `lua/settings/init.lua` + `vscode.lua` |
| keymaps | `nvchad.mappings` -> `lua/mappings.lua` | `lua/settings/vscode.lua` |
| IDE | `lua/ide/` (Source Control, Run and Debug) | VSCode's own views, same keys |

Load order in the terminal (later wins): NvChad options -> your `settings` ->
NvChad mappings -> `lua/mappings.lua`. So your options override NvChad's, and on a
keymap conflict NvChad's key wins.

Where to add things:

- **both hosts** -> `lua/plugins/common/` (flash, treesitter, accelerated-jk, mini.*)
- **terminal only** -> `lua/plugins/nvim/` (LSP, cmp, DAP, telescope, ...)
- **VSCode only** -> `lua/plugins/vscode/`
- **NvChad UI / theme / dashboard** -> `lua/chadrc.lua` (`<leader>th` to try themes)

Note that lazy.nvim's `import` only picks up `*.lua` directly inside the imported
directory plus subdirectories that contain an `init.lua`. That is why
`lua/plugins/nvim/dap/custom.lua` is a plain helper module and not treated as a
plugin spec -- don't add an `init.lua` next to it.

### IDE layer (terminal only)

One sidebar at a time, like VSCode's activity bar: nvim-tree (`<C-n>`),
Source Control (`<leader>gg`), Run and Debug (`<leader>dd`). Press `?` inside a
panel for all its keys.

**Source Control** -- `<leader>gg` / `:IdeScm`

- commit message box on top (`<C-s>` commits; nothing staged -> asks to stage all)
- Merge / Staged / Changes groups; `<CR>` opens a side-by-side diff in a tab
- `s` `u` `-` stage/unstage/toggle (file or whole group), `X` discard, `C` commit,
  `A` amend, `p` push (publishes new branches), `P` pull, `f` fetch, `b` switch branch
- in any file: `]h` `[h` hunks, `<leader>gs` stage hunk/selection,
  `<leader>gr` revert hunk, `<leader>gp` peek, `<leader>gb` blame, `<leader>gd` diff file

**Run and Debug** -- `<leader>dd` / `:IdeDebug`

- configurations from `dap.configurations` **and `./.vscode/launch.json`** -- the same
  file VSCode uses (`"type": "node"` and `${command:pickProcess}` work in both);
  `:IdeLaunchJson` creates one
- VARIABLES (expand objects, changed values highlighted, `e` set value),
  WATCH (`a` add, persisted per project), CALL STACK (`<CR>` switches frame),
  BREAKPOINTS (exception filters, conditions, `D` clear all)
- floating toolbar (mouse clickable) and the Debug Console at the bottom
- keys: `F5` start/continue, `F6` pause, `⇧F5` stop, `F9` breakpoint, `F10` over,
  `F11` into, `⇧F11`/`F12` out, `<leader>dc` conditional bp, `<leader>dw` add to watch,
  `<leader>dC` run to cursor, `<leader>du` classic nvim-dap-ui

The older `main` (terminal only), `nvim-for-vscode` (VSCode only) and `unified`
branches are kept for reference.
