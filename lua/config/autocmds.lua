-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
-- Add any additional autocmds here

-- tb-vim opens browser text fields here; the text goes back into the page, so never reformat it.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = vim.api.nvim_create_augroup("tb_vim_edit", { clear = true }),
  pattern = "*/tb-vim-edit-*/edit.md",
  callback = function(event)
    vim.b[event.buf].autoformat = false
    vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(event.buf), 0 })
    vim.cmd.startinsert({ bang = true })
  end,
})
