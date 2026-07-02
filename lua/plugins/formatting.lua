local function find_config(bufnr, config_files)
  local bufname = vim.api.nvim_buf_get_name(bufnr)
  if bufname == "" then
    return nil
  end
  local path = vim.fs.dirname(bufname)
  return vim.fs.find(config_files, {
    upward = true,
    path = path,
  })[1]
end

--- Read package.json files from the buffer directory up to the workspace root
---@param bufnr number
---@return string[]
local function read_package_jsons(bufnr)
  local bufname = vim.api.nvim_buf_get_name(bufnr)
  if bufname == "" then
    return {}
  end

  local path = vim.fs.dirname(bufname)
  local package_jsons = vim.fs.find("package.json", {
    upward = true,
    path = path,
    limit = math.huge,
  })
  local contents = {}

  for _, package_json in ipairs(package_jsons) do
    local file = io.open(package_json, "r")
    if file then
      table.insert(contents, file:read("*a"))
      file:close()
    end
  end

  return contents
end

--- Check if any package.json in the upward workspace path contains exact text
---@param bufnr number
---@param text string
---@return boolean
local function package_json_contains(bufnr, text)
  for _, content in ipairs(read_package_jsons(bufnr)) do
    if content:find(text, 1, true) ~= nil then
      return true
    end
  end

  return false
end

--- Check if any package.json in the upward workspace path references a package name
---@param bufnr number
---@param package_name string
---@return boolean
local function package_json_has(bufnr, package_name)
  return package_json_contains(bufnr, '"' .. package_name .. '"')
end

--- Check if oxfmt is configured for a given buffer
---@param bufnr number
---@return boolean
local function has_oxfmt_config(bufnr)
  return find_config(bufnr, { ".oxfmtrc.json", "oxfmt.json" }) ~= nil or package_json_has(bufnr, "oxfmt")
end

--- Check if biome is configured for a given buffer
---@param bufnr number
---@return boolean
local function has_biome_config(bufnr)
  return find_config(bufnr, { "biome.json", "biome.jsonc" }) ~= nil or package_json_has(bufnr, "@biomejs/biome")
end

--- Check if eslint is configured for a given buffer
---@param bufnr number
---@return boolean
local function has_eslint_config(bufnr)
  return find_config(bufnr, {
    ".eslintrc",
    ".eslintrc.js",
    ".eslintrc.cjs",
    ".eslintrc.json",
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
  }) ~= nil or package_json_has(bufnr, "eslint")
end

--- Check if prettier is configured for a given buffer
---@param bufnr number
---@return boolean
local function has_prettier_config(bufnr)
  return find_config(bufnr, {
    ".prettierrc",
    ".prettierrc.json",
    ".prettierrc.yml",
    ".prettierrc.yaml",
    ".prettierrc.json5",
    ".prettierrc.js",
    ".prettierrc.cjs",
    ".prettierrc.toml",
    "prettier.config.js",
    "prettier.config.cjs",
  }) ~= nil or package_json_has(bufnr, "prettier")
end

--- Check if package.json indicates prettier is the JS formatting pipeline
---@param bufnr number
---@return boolean
local function has_prettier_format_pipeline(bufnr)
  return has_prettier_config(bufnr)
    and (
      package_json_has(bufnr, "prettier")
      or package_json_has(bufnr, "eslint-plugin-prettier")
      or package_json_contains(bufnr, "eslint --fix")
      or package_json_contains(bufnr, "prettier --write")
      or package_json_contains(bufnr, "prettier --check")
    )
end

--- Check if eslint and prettier are configured together
---@param bufnr number
---@return boolean
local function has_eslint_prettier_pipeline(bufnr)
  return has_eslint_config(bufnr) and has_prettier_config(bufnr)
end

--- Check if package.json indicates biome owns formatting, not just linting
---@param bufnr number
---@return boolean
local function has_biome_format_pipeline(bufnr)
  if not has_biome_config(bufnr) then
    return false
  end

  if has_eslint_prettier_pipeline(bufnr) or has_prettier_format_pipeline(bufnr) then
    return false
  end

  if package_json_contains(bufnr, "biome format") or package_json_contains(bufnr, "biome check") then
    return true
  end

  return true
end

--- Dynamic formatter selection: oxfmt > eslint/prettier > biome > prettier
---@param bufnr number
---@return table
local function oxfmt_or_biome_or_prettier(bufnr)
  -- Priority 1: oxfmt (if configured)
  if has_oxfmt_config(bufnr) then
    return { "oxfmt", stop_after_first = true }
  end

  -- Priority 2: eslint + prettier. LazyVim's eslint extra applies eslint
  -- fixes through the eslint LSP; conform should run prettier for these repos.
  if has_eslint_prettier_pipeline(bufnr) then
    return { "prettier", stop_after_first = true }
  end

  -- Priority 3: biome (if configured)
  if has_biome_format_pipeline(bufnr) then
    return { "biome", stop_after_first = true }
  end

  -- Priority 4: prettier (if configured or as default)
  if has_prettier_config(bufnr) then
    return { "prettier", stop_after_first = true }
  end

  -- Default to prettier if no config is found
  return { "prettier", stop_after_first = true }
end

-- Filetypes that support oxfmt (subset of prettier-compatible types)
-- See: https://oxc.rs/docs/guide/usage/formatter.html
local oxfmt_supported_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "vue",
  "css",
  "scss",
  "less",
  "json",
  "jsonc",
  "yaml",
  "html",
  "markdown",
  "markdown.mdx",
  "graphql",
  "handlebars",
}

-- Additional filetypes that use biome/prettier but not oxfmt
local biome_prettier_only_filetypes = {}

return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      opts.formatters.oxfmt = {
        args = { "--write", "$FILENAME" },
        stdin = false,
      }
      opts.formatters.biome = vim.tbl_deep_extend("force", opts.formatters.biome or {}, {
        condition = function(_, ctx)
          return has_biome_format_pipeline(ctx.buf)
        end,
      })
      opts.formatters["biome-check"] = vim.tbl_deep_extend("force", opts.formatters["biome-check"] or {}, {
        condition = function(_, ctx)
          return has_biome_format_pipeline(ctx.buf)
        end,
      })

      opts.formatters_by_ft = opts.formatters_by_ft or {}
      for _, ft in ipairs(oxfmt_supported_filetypes) do
        opts.formatters_by_ft[ft] = oxfmt_or_biome_or_prettier
      end
      for _, ft in ipairs(biome_prettier_only_filetypes) do
        opts.formatters_by_ft[ft] = function(bufnr)
          if has_eslint_prettier_pipeline(bufnr) then
            return { "prettier", stop_after_first = true }
          end
          if has_biome_format_pipeline(bufnr) then
            return { "biome", stop_after_first = true }
          end
          return { "prettier", stop_after_first = true }
        end
      end
    end,
  },
}
