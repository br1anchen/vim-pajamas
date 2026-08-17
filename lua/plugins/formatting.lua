local js = require("config.js")

--- Filetypes each formatter can actually parse.
---
--- The oxfmt list was checked against `oxfmt --stdin-filepath`: astro is
--- rejected outright, and svelte comes back unchanged rather than formatted, so
--- both are left off. Biome's list is from its language-support page.
local supports = {
  oxfmt = {
    "css",
    "graphql",
    "handlebars",
    "html",
    "javascript",
    "javascriptreact",
    "json",
    "jsonc",
    "less",
    "markdown",
    "markdown.mdx",
    "scss",
    "typescript",
    "typescriptreact",
    "vue",
    "yaml",
  },
  ["biome-check"] = {
    "astro",
    "css",
    "graphql",
    "javascript",
    "javascriptreact",
    "json",
    "jsonc",
    "scss",
    "svelte",
    "typescript",
    "typescriptreact",
    "vue",
  },
  prettier = {
    "astro",
    "css",
    "graphql",
    "handlebars",
    "html",
    "javascript",
    "javascriptreact",
    "json",
    "jsonc",
    "less",
    "markdown",
    "markdown.mdx",
    "scss",
    "svelte",
    "typescript",
    "typescriptreact",
    "vue",
    "yaml",
  },
}

--- @type table<string, table<string, true>>
local handles = {}
--- @type table<string, true>
local filetypes = {}
for formatter, fts in pairs(supports) do
  handles[formatter] = {}
  for _, ft in ipairs(fts) do
    handles[formatter][ft] = true
    filetypes[ft] = true
  end
end

--- Pick the single formatter that owns this buffer.
---
--- The repo's choice wins, but a formatter that cannot parse the filetype is
--- skipped rather than run on it: prettier covers every filetype here, so it is
--- the fallback.
--- @param bufnr integer
--- @return string[]
local function pick(bufnr)
  local ft = vim.bo[bufnr].filetype
  local chosen = js.formatter(bufnr)
  if handles[chosen][ft] then
    return { chosen }
  end
  return handles.prettier[ft] and { "prettier" } or {}
end

return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      -- Both resolve a `cwd` from their own config file. Requiring it keeps
      -- them from quietly reformatting a repo with built-in defaults when the
      -- config turns out to live outside the buffer's tree.
      for _, formatter in ipairs({ "oxfmt", "biome-check" }) do
        opts.formatters[formatter] =
          vim.tbl_deep_extend("force", opts.formatters[formatter] or {}, { require_cwd = true })
      end

      opts.formatters_by_ft = opts.formatters_by_ft or {}
      for ft in pairs(filetypes) do
        opts.formatters_by_ft[ft] = pick
      end
    end,
  },
}
