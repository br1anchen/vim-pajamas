--- Detection for the JavaScript/TypeScript toolchain a repo actually uses.
---
--- Two questions get answered here:
---   * which TypeScript does the repo pin, and can it speak LSP itself?
---   * which linter/formatter owns the repo, given oxc > biome > eslint/prettier?
---
--- Binaries are deliberately left alone: lspconfig and conform both already
--- prefer `node_modules/.bin`. This module only decides *which* tool is in
--- charge, never where it lives.

local M = {}

--- Package-manager lockfiles mark the project root. These are the same markers
--- lspconfig's `tsc`/`vtsls`/`eslint` configs use, so our answers line up with
--- the roots those servers pick for themselves.
local lockfiles = { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }

--- Config files that mean "this repo uses that tool".
M.config_files = {
  oxlint = { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts" },
  oxfmt = { ".oxfmtrc.json", ".oxfmtrc.jsonc", "oxfmt.config.ts" },
  biome = { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" },
  eslint = {
    ".eslintrc",
    ".eslintrc.js",
    ".eslintrc.cjs",
    ".eslintrc.mjs",
    ".eslintrc.json",
    ".eslintrc.yaml",
    ".eslintrc.yml",
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
    "eslint.config.ts",
    "eslint.config.mts",
  },
}

--- Whether the repo owning `bufnr` configures `tool`.
--- @param bufnr integer
--- @param tool string key of `M.config_files`
--- @return boolean
function M.configures(bufnr, tool)
  return vim.fs.root(bufnr, M.config_files[tool]) ~= nil
end

--- Project root for a buffer: nearest lockfile, else the git root.
--- @param bufnr integer
--- @return string?
function M.root(bufnr)
  return vim.fs.root(bufnr, lockfiles) or vim.fs.root(bufnr, ".git")
end

--- @param root string
--- @return integer? major version of the repo-local `typescript` package
local function typescript_major(root)
  local manifest = io.open(vim.fs.joinpath(root, "node_modules", "typescript", "package.json"), "r")
  if not manifest then
    return nil
  end
  local content = manifest:read("*a")
  manifest:close()

  local ok, json = pcall(vim.json.decode, content)
  if not ok or type(json) ~= "table" or type(json.version) ~= "string" then
    return nil
  end
  return tonumber(json.version:match("^(%d+)"))
end

--- @class ConfigJsTypescript
--- @field native boolean whether the pinned compiler speaks LSP itself
--- @field cmd string? path to the repo-local server binary, when it does

--- @param root string
--- @return ConfigJsTypescript?
local function detect(root)
  -- The `@typescript/native-preview` package installs the native server as
  -- `tsgo`; TypeScript 7 proper ships the same server as `tsc`.
  local tsgo = vim.fs.joinpath(root, "node_modules", ".bin", "tsgo")
  if vim.fn.executable(tsgo) == 1 then
    return { native = true, cmd = tsgo }
  end

  local major = typescript_major(root)
  if not major then
    return nil
  end

  local tsc = vim.fs.joinpath(root, "node_modules", ".bin", "tsc")
  if major >= 7 and vim.fn.executable(tsc) == 1 then
    return { native = true, cmd = tsc }
  end

  -- TypeScript 6 and older have no LSP mode at all: `tsc --lsp` exits 1
  -- immediately. Those repos have to be driven through vtsls, which loads the
  -- repo's own `typescript` lib as its tsserver.
  return { native = false }
end

--- @type table<string, ConfigJsTypescript|false>
local cache = {}

--- What TypeScript the repo at `root` pins, or nil when it pins none.
--- @param root string
--- @return ConfigJsTypescript?
function M.typescript(root)
  local hit = cache[root]
  if hit == nil then
    hit = detect(root) or false
    cache[root] = hit
  end
  return hit or nil
end

--- Forget memoized toolchains, for after an install changes what a repo pins.
function M.reset()
  cache = {}
end

--- Linter that owns the buffer's repo. Priority: oxlint > biome > eslint.
--- @param bufnr integer
--- @return "oxlint"|"biome"|"eslint"|nil
function M.linter(bufnr)
  for _, tool in ipairs({ "oxlint", "biome", "eslint" }) do
    if M.configures(bufnr, tool) then
      return tool
    end
  end
  return nil
end

--- Formatter that owns the buffer's repo. Priority: oxfmt > biome > prettier.
--- Prettier is the fallback because it is the only one of the three that is
--- useful without a config file of its own.
--- @param bufnr integer
--- @return "oxfmt"|"biome-check"|"prettier"
function M.formatter(bufnr)
  if M.configures(bufnr, "oxfmt") then
    return "oxfmt"
  end
  if M.configures(bufnr, "biome") then
    return "biome-check"
  end
  return "prettier"
end

return M
