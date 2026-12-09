require "nvchad.autocmds"

-- `q` closes quickfix / location-list windows (e.g. an "LSP locations" list).
vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf",
  callback = function(args)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = args.buf, nowait = true, desc = "close list" })
  end,
})
