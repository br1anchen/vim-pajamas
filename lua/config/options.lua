-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- vim.opt.winbar = "%=%m %f"

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.g.lazyvim_prettier_needs_config = false

-- vtsls is the baseline TypeScript LSP; `lua/plugins/lsp.lua` hands buffers off
-- to the native `tsc` server instead in repos that pin TypeScript 7 or newer.
vim.g.lazyvim_ts_lsp = "vtsls"

-- Use LazyVim's default Python LSP stack.
vim.g.lazyvim_python_lsp = "pyright"
vim.g.lazyvim_python_ruff = "ruff"

-- Enable auto-format on save
vim.g.autoformat = true
