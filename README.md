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

This branch (`nvchad`) follows the [NvChad starter](https://github.com/NvChad/starter)
layout on top of [NvChad v2.5](https://github.com/NvChad/NvChad): stock NvChad look
(theme `cobalt2`, our own: `lua/themes/cobalt2.lua`), your options and keymaps, plus a VSCode-like IDE layer.
It still detects its host at startup -- no branch switching required.

```
init.lua                 starter init + VSCode branch
lua/chadrc.lua           NvChad UI / theme (<leader>th to try themes)
lua/themes/cobalt2.lua   own base46 theme (Cobalt2-like); any file here is a theme
lua/options.lua          nvchad.options -> common.options -> terminal options
lua/mappings.lua         nvchad.mappings -> common.mappings -> terminal keys
lua/autocmds.lua         nvchad.autocmds
lua/configs/lazy.lua     lazy.nvim options
lua/configs/dap.lua      helper module used by lua/plugins/dap.lua
lua/plugins/*.lua        terminal plugins (merged over NvChad's own specs)
lua/common/              shared by both hosts: options, mappings, plugins/
lua/hosts/vscode.lua     VSCode-only keymaps (vscode.action ...)
lua/ide/                 Source Control / Run and Debug sidebars
```

| | terminal `nvim` | VSCode + [vscode-neovim](https://github.com/vscode-neovim/vscode-neovim) |
|---|---|---|
| detected by | `vim.g.vscode == nil` | `vim.g.vscode` is set |
| base | NvChad (`lua/chadrc.lua`) | none -- VSCode renders everything |
| plugins | NvChad + `lua/common/plugins/` + `lua/plugins/` | `lua/common/plugins/` |
| options | `lua/options.lua` (includes `lua/common/options.lua`) | `lua/common/options.lua` |
| keymaps | `lua/mappings.lua` (includes `lua/common/mappings.lua`) | `lua/common/mappings.lua` + `lua/hosts/vscode.lua` |
| IDE | `lua/ide/` (Source Control, Run and Debug) | VSCode's own views, same keys |

Your options override NvChad's (relativenumber, wrap, tabstop=4, ...). Keymaps that
clashed with NvChad's were dropped in NvChad's favour: close buffer is `<leader>x`,
fuzzy find in buffer `<leader>fz`, LSP rename `<leader>ra`.

`clipboard=unnamedplus` comes from NvChad. To make only `<leader>y` use the system
clipboard again, uncomment `option.clipboard = ""` at the end of `lua/options.lua`.

`lua/chadrc.lua` changes are compiled into base46's cache; `init.lua` rebuilds that
cache on startup whenever `chadrc.lua` is newer than it (e.g. after `git pull`).

lazy.nvim's `import` only picks up `*.lua` directly inside the imported directory
plus subdirectories that contain an `init.lua`, so keep helper modules out of
`lua/plugins/` (they go in `lua/configs/`).

### Sessions, terminal, command line (terminal only)

- **Sessions** (`lua/configs/session.lua`, persistence.nvim): `nvim` or `nvim .` in a
  project restores its last buffers, splits, cursor positions and sidebar
  (nvim-tree / Source Control / Run and Debug). `nvim file` opens just the file.
  `<leader>qs` restore this dir, `<leader>ql` restore last, `<leader>qd` don't save.
- **Terminal panel** like VSCode: `` Ctrl+` `` / `Cmd+J` / `<C-\>` toggle a full-width
  terminal at the bottom (hidden -> open, shown -> focus, focused -> hide).
  `` Ctrl+` `` and `Cmd+J` need a terminal that reports them (kitty keyboard
  protocol, e.g. Ghostty, kitty, WezTerm; iTerm2: *Report keys using CSI u*);
  `<C-\>` works everywhere. In the terminal, `<C-x>` = normal mode, then
  `<C-h/j/k/l>` or any `<leader>` key.
- **Breadcrumbs** (`lua/ide/breadcrumbs.lua`): `server > lib > stats >  aggregate.js > 󰊕 fn`
  above each file window, like VSCode; `●` when modified, leading folders become
  `…` when the window is narrow.
  Functions / classes around the cursor come from treesitter (a short walk up
  from the cursor, debounced; ~0.05 ms per update), no LSP requests.
- **Go to definition** (`gd`, `gD`, `<leader>D`): one distinct result jumps, several
  open a telescope picker instead of the bottom "LSP locations" quickfix window.
  `q` closes any quickfix / location list.
- **Jump between windows**: `<C-w>p` labels every other window (editors, nvim-tree,
  Source Control / Run and Debug, terminals) -- press its letter. With only one
  other window it jumps straight there. Also `<C-h/j/k/l>`, `<leader>l` (previous
  window), `<C-w>w` (cycle).
- **Command-line menu**: `<Tab>`/`<S-Tab>`, `<C-n>`/`<C-p>`, `<Down>`/`<Up>`,
  `<C-j>`/`<C-k>`.
- **`jk`** leaves insert mode. Under VSCode add to settings.json:
  `"vscode-neovim.compositeKeys": { "jk": { "command": "vscode-neovim.escape" } }`.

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
- floating toolbar (mouse clickable) and a bottom panel with tabs
  `DEBUG CONSOLE │ JAVASCRIPT DEBUG TERMINAL` (click, or `<Tab>`/`<S-Tab>` in normal
  mode; `<leader>dr` console, `<leader>dt` terminal). Stopping at a breakpoint opens
  the code in an editor window, never in the panel.
- **JavaScript Debug Terminal** -- `<leader>dt` / `:IdeJsDebugTerminal` (also in the
  `F5` list): a shell where every node process (`node app.js`, `npm run dev`,
  `npx jest`) attaches by itself, like VSCode's; `exit` ends it. Same key in VSCode.
  The toolbar acts on the program running in it: Stop (`⇧F5`, `<leader>dx`) ends
  the program (also while paused) and keeps the shell, Disconnect detaches and
  leaves it running. `<C-x>` leaves terminal mode (`<C-\>` is the Cmd+J terminal).
- Debug Console (`<leader>dr`): type an expression on the `dap>` line, `<CR>` to
  evaluate; completion (variables, functions, `process.env.…`) comes from the
  debugger (cmp-dap)
- keys: `F5` start/continue, `F6` pause, `⇧F5` stop, `F9` breakpoint, `F10` over,
  `F11` into, `⇧F11`/`F12` out, `<leader>dc` conditional bp, `<leader>dw` add to watch,
  `<leader>dC` run to cursor, `<leader>du` classic nvim-dap-ui

The older `main` (terminal only), `nvim-for-vscode` (VSCode only) and `unified`
branches are kept for reference.
