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

-- Providers. The node/python hosts come from nix (see
-- `home-manager/lazyvim.nix`) rather than PATH, so mise still owns `node` and
-- `python3` for projects. Perl and ruby have no plugins here.
vim.g.node_host_prog = vim.env.NVIM_NODE_HOST_PROG
vim.g.python3_host_prog = vim.env.NVIM_PYTHON3_HOST_PROG
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
