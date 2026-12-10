# nvim-config

個人 Neovim 設定：以 [NvChad v2.5](https://github.com/NvChad/NvChad) 為基礎，加上仿 VSCode 的
Source Control、Run and Debug、終端機面板與自製 Cobalt2 主題。同一份設定也能給 VSCode 的
[vscode-neovim](https://github.com/vscode-neovim/vscode-neovim) 使用，啟動時自動判斷。

## 🚀 安裝

需要：Neovim 0.11+（目前用 0.12）、git、Node.js（debugger 用）、一套 [Nerd Font](https://www.nerdfonts.com/)。

1. 備份舊設定

   ```sh
   mv ~/.config/nvim{,.bak}
   # 建議一起備份
   mv ~/.local/share/nvim{,.bak}
   mv ~/.local/state/nvim{,.bak}
   mv ~/.cache/nvim{,.bak}
   ```

2. 下載

   ```sh
   git clone https://github.com/Subaruuuu/nvim-config ~/.config/nvim
   ```

3. 啟動 `nvim`，第一次會自動安裝 plugin、LSP 與 debugger（`:Lazy`、`:Mason` 可查看進度）。

4. 想換回舊設定

   ```sh
   rm -rf ~/.config/nvim
   mv ~/.config/nvim.bak ~/.config/nvim
   ```

### 搭配 VSCode

1. 安裝 vscode-neovim 擴充套件，它預設就會讀 `~/.config/nvim`。
2. 在 VSCode 的 settings.json 加上這段，讓 `jk` 能離開 insert mode：

   ```json
   "vscode-neovim.compositeKeys": { "jk": { "command": "vscode-neovim.escape" } }
   ```

## NOTE

Follows the [NvChad starter](https://github.com/NvChad/starter) layout on top of
[NvChad v2.5](https://github.com/NvChad/NvChad): stock NvChad look (theme `cobalt2`,
our own: `lua/themes/cobalt2.lua`), your options and keymaps, plus a VSCode-like IDE layer.
It detects its host at startup -- no branch switching required.

```
init.lua                 starter init + VSCode branch
lua/chadrc.lua           NvChad UI / theme (<leader>th to try themes)
lua/themes/cobalt2.lua   own base46 theme (Cobalt2-like); any file here is a theme
lua/options.lua          nvchad.options -> common.options -> terminal options
lua/mappings.lua         nvchad.mappings -> common.mappings -> terminal keys
lua/autocmds.lua         nvchad.autocmds
lua/configs/lazy.lua     lazy.nvim options
lua/configs/             helper modules (lsp, session, dap)
lua/plugins/*.lua        terminal plugins (merged over NvChad's own specs)
lua/common/              shared by both hosts: options, mappings, plugins/
lua/hosts/vscode.lua     VSCode-only keymaps (vscode.action ...)
lua/ide/                 Source Control / Run and Debug / breadcrumbs
```

| | terminal `nvim` | VSCode + [vscode-neovim](https://github.com/vscode-neovim/vscode-neovim) |
|---|---|---|
| detected by | `vim.g.vscode == nil` | `vim.g.vscode` is set |
| base | NvChad (`lua/chadrc.lua`) | none -- VSCode renders everything |
| plugins | NvChad + `lua/common/plugins/` + `lua/plugins/` | `lua/common/plugins/` |
| options | `lua/options.lua` (includes `lua/common/options.lua`) | `lua/common/options.lua` |
| keymaps | `lua/mappings.lua` (includes `lua/common/mappings.lua`) | `lua/common/mappings.lua` + `lua/hosts/vscode.lua` |
| IDE | `lua/ide/` (Source Control, Run and Debug) | VSCode's own views, same keys |

## 功能一覽

`<leader>` 是空白鍵。忘記按鍵時：`<leader>ch` 看 NvChad 的按鍵表，`<leader>wK` 看全部按鍵，
側邊面板裡按 `?` 看該面板的按鍵。

### 外觀

- 主題 **cobalt2**（`lua/themes/cobalt2.lua`），顏色照 VSCode Cobalt2 截圖取色。`<leader>th` 可換主題。
- 括號依層級上色（金 → 粉紫 → 藍），同 VSCode。
- **Breadcrumbs**：每個檔案上方顯示 `server > lib > stats > aggregate.js > 󰊕 函式名`，
  有未存檔的修改時會加 `●`。

### 編輯

| 按鍵 | 功能 |
|---|---|
| `jk` | 離開 insert mode |
| `<C-s>` | 存檔 |
| `<leader>/` | 註解 / 取消註解 |
| `s` / `S` | flash 跳轉（輸入字首，再按標籤字母）/ 依語法結構選取 |
| `J` / `K`（visual） | 上下移動選取的行 |
| `<Tab>` / `<S-Tab>`（visual） | 縮排 / 反縮排 |
| `y` / `<leader>y` | 複製（都會進系統剪貼簿） |
| `am` `im` `ac` `ic` | 選取函式 / class（例如 `dim` 刪除函式內容） |
| 方向鍵 | 停用，請用 `hjkl` |

### 檔案、搜尋、buffer

| 按鍵 | 功能 |
|---|---|
| `<C-n>` / `<leader>e` | 開關檔案樹 / 跳到檔案樹 |
| `<leader>ff` | 找檔案（不含 .gitignore 裡的檔案） |
| `<leader>fa` | 找所有檔案（含隱藏與 .gitignore 的，例如 `env/`） |
| `<leader>fg` / `<leader>fw` | 全專案搜尋文字 |
| `<leader>fz` | 在目前檔案裡模糊搜尋 |
| `<leader>fb` / `<leader>?` | 已開的 buffer / 最近開過的檔案 |
| `<S-h>` / `<S-l>` 或 `<Tab>` / `<S-Tab>` | 上一個 / 下一個 buffer |
| `<leader>x` | 關閉 buffer |

檔案樹會顯示 `node_modules` 等被 .gitignore 忽略的檔案。

### 視窗

| 按鍵 | 功能 |
|---|---|
| `<C-h/j/k/l>` | 移到左 / 下 / 上 / 右的視窗 |
| `<C-w>p` | 每個視窗出現一個字母，按字母就跳過去 |
| `<leader>l` | 回到上一個視窗 |

### 終端機

| 按鍵 | 功能 |
|---|---|
| `` Ctrl+` `` / `Cmd+J` / `<C-\>` | 下方終端機：沒開就開、開了沒焦點就跳過去、在裡面就收起來 |
| `<C-x>` | 離開終端機輸入模式（之後可用 `<C-h/j/k/l>` 或 `<leader>` 鍵） |
| `<leader>h` / `<leader>v` | 另開水平 / 垂直終端機 |

`` Ctrl+` `` 與 `Cmd+J` 需要支援 kitty keyboard protocol 的終端機（Ghostty、kitty、WezTerm；
iTerm2 要開 *Report keys using CSI u*），`<C-\>` 到處都能用。

### LSP

| 按鍵 | 功能 |
|---|---|
| `gd` / `gD` / `<leader>D` | 跳到定義 / 宣告 / 型別定義（多個結果時用選單挑） |
| `gr` / `gi` | 找所有引用 / 實作 |
| `K` | 顯示說明 |
| `<leader>ra` | 重新命名 |
| `<leader>ca` | Code action |
| `<leader>fm` / `<leader>cf` | 格式化 |
| `<leader>da` | 列出所有錯誤與警告 |

### 專案進度（Session）

在專案資料夾執行 `nvim` 或 `nvim .`，會自動還原上次開的檔案、分割視窗、游標位置與側邊欄。
`nvim 檔名` 則只開該檔案。

| 按鍵 | 功能 |
|---|---|
| `<leader>qs` | 還原這個資料夾的進度 |
| `<leader>ql` | 還原最後一次的進度 |
| `<leader>qd` | 這次離開時不要存 |

### 命令列

`:` 的補全選單可以用 `<Tab>` / `<S-Tab>`、`<C-n>` / `<C-p>`、`<Down>` / `<Up>`、`<C-j>` / `<C-k>` 上下選。

### Source Control（`<leader>gg`）

左側面板，用法同 VSCode：上方輸入 commit 訊息（`<C-s>` 送出，沒有 stage 的話會問要不要全部 stage）。

| 面板裡的按鍵 | 功能 |
|---|---|
| `<CR>` | 開左右對照的 diff |
| `e` | 開啟檔案 |
| `s` / `u` / `-` | stage / unstage / 切換 |
| `S` / `U` | 全部 stage / 全部 unstage |
| `X` | 捨棄修改 |
| `c` / `C` / `A` | 寫 commit 訊息 / commit / amend |
| `p` / `P` / `f` | push / pull / fetch |
| `b` | 切換分支 |
| `]c` / `[c`（diff 裡） | 下一個 / 上一個差異 |

| 在任何檔案裡 | 功能 |
|---|---|
| `]h` / `[h` | 下一個 / 上一個修改區塊 |
| `<leader>gs` / `<leader>gr` | stage / 還原這個區塊（visual 時是選取範圍） |
| `<leader>gp` | 預覽這個區塊的修改 |
| `<leader>gb` | 這行是誰改的 |
| `<leader>gd` | 整個檔案的 diff |

游標所在那行的行尾會顯示最後的修改者與時間。

### Run and Debug（`<leader>dd`）

左側面板顯示 VARIABLES、WATCH、CALL STACK、BREAKPOINTS；上方有浮動工具列
（繼續 / 暫停、step over / into / out、重新啟動、Disconnect、停止，可用滑鼠點）；
下方面板用分頁切換 **DEBUG CONSOLE** 與 **JAVASCRIPT DEBUG TERMINAL**。

設定來源：內建的「Launch file」、「Attach to process」，以及專案裡的 `.vscode/launch.json`
（和 VSCode 共用同一個檔案，`:IdeLaunchJson` 可建立）。

| 按鍵 | 功能 |
|---|---|
| `F5` | 開始（選設定）/ 繼續 |
| `⇧F5` / `<leader>dx` | 停止 |
| `F6` | 暫停 |
| `F9` / `<leader>db` | 設定 / 取消中斷點 |
| `<leader>dc` | 條件中斷點 |
| `F10` / `F11` / `⇧F11` | step over / into / out |
| `<leader>dC` | 執行到游標處 |
| `<leader>dw` | 把游標下的字或選取範圍加到 WATCH |
| `<leader>dt` | 開 JavaScript Debug Terminal |
| `<leader>dr` | 開 Debug Console |
| `<leader>du` | 舊版 nvim-dap-ui 介面 |

| 面板裡的按鍵 | 功能 |
|---|---|
| `<CR>` | 展開 / 切換 frame / 跳到中斷點 / 執行設定 |
| `a` / `e` | 新增 watch / 編輯 watch、條件或變數值 |
| `x` / `D` | 刪除 watch 或中斷點 / 刪除全部中斷點 |
| `y` | 複製值 |

**JavaScript Debug Terminal**（`<leader>dt`）：用法同 VSCode。在裡面執行
`node app.js`、`npm run dev`、`npx jest` 等，程式會自動連上 debugger。

- 停止：工具列的停止、`⇧F5`，或在終端機按 `Ctrl+C`（程式沒停在中斷點時）。只停掉程式，終端機保留。
- Disconnect：只斷開 debugger，程式繼續跑。
- 打 `exit` 關掉終端機。

**Debug Console**（`<leader>dr`）：在 `dap>` 那行輸入運算式（例如 `process.env.NODE_ENV`），
`<CR>` 執行。程式停在中斷點時有自動補全。

**下方面板切換分頁**：滑鼠點分頁，或在一般模式按 `<Tab>` / `<S-Tab>`。在終端機裡要先按 `<C-x>`。

### 在 VSCode 裡

同樣的按鍵會呼叫 VSCode 自己的功能：

| 按鍵 | 功能 |
|---|---|
| `<S-h>` / `<S-l>` | 上一個 / 下一個分頁 |
| `<leader>bc` | 關閉分頁 |
| `<leader>e` | 檔案總管 |
| `<leader>ff` / `<leader>fg` | 找檔案 / 全專案搜尋 |
| `<leader>rn` / `<leader>ca` | 重新命名 / Quick fix |
| `<leader>gg` / `<leader>gd` | Source Control / 檔案 diff |
| `<leader>gs` / `<leader>gr` / `<leader>gp` | stage / 還原 / 預覽修改區塊 |
| `]h` / `[h` | 下一個 / 上一個修改區塊 |
| `<leader>dd` / `<leader>db` / `<leader>dc` | Run and Debug / 中斷點 / 條件中斷點 |
| `<leader>dw` / `<leader>dC` / `<leader>dt` | 加到 watch / 執行到游標 / JavaScript Debug Terminal |

flash（`s` / `S`）、`jk`、visual 模式的移動與縮排在兩邊都一樣。

## 維護備註

- 改了 `lua/chadrc.lua` 或 `lua/themes/*.lua` 後，下次啟動會自動重建主題快取。
- `lua/plugins/` 下的檔案都會被當成 plugin 設定載入，輔助模組請放 `lua/configs/`。
- 預設 `y` 就會複製到系統剪貼簿（NvChad 的設定）。想改成只有 `<leader>y` 才進系統剪貼簿：
  取消 `lua/options.lua` 裡 `option.clipboard = ""` 的註解。
- 舊的 `nvim-for-vscode`、`unified` 分支保留作參考。
