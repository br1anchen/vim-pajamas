return {
  "mfussenegger/nvim-lint",
  opts = {
    -- Event to trigger linters
    events = { "BufWritePost", "BufReadPost", "InsertLeave" },
    linters_by_ft = {
      lua = { "luacheck" },
      sh = { "shellcheck" },
      css = { "stylelint" },
      nix = { "statix" },
      python = { "ruff" },
      -- Use the "*" filetype to run linters on all filetypes.
      -- ['*'] = { 'global linter' },
      -- Use the "_" filetype to run linters on filetypes that don't have other linters configured.
      -- ['_'] = { 'fallback linter' },
    },
    -- LazyVim extension to easily override linter options
    -- or add custom linters.
    ---@type table<string,table>
    linters = {
      -- -- Example of using selene only when a selene.toml file is present
      -- selene = {
      --   -- `condition` is another LazyVim extension that allows you to
      --   -- dynamically enable/disable linters based on the context.
      --   condition = function(ctx)
      --     return vim.fs.find({ "selene.toml" }, { path = ctx.filename, upward = true })[1]
      --   end,
      -- },
      ["markdownlint-cli2"] = {
        condition = function(ctx)
          return not ctx.filename:find("/tb%-vim%-edit%-")
        end,
      },
      luacheck = {
        -- `args` is another LazyVim extension that allows you to
        -- dynamically set linter arguments based on the context.
        args = function(ctx)
          return { "--globals", "vim" }
        end,
      },
    },
  },
}
