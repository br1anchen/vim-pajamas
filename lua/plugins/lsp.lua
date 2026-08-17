local js = require("config.js")

--- Quiet inlay hints, shared by both TypeScript servers.
---
--- vtsls reads these under `typescript`, the native server under `js/ts`.
local quiet_inlay_hints = {
  parameterNames = { enabled = "none" },
  parameterTypes = { enabled = false },
  variableTypes = { enabled = false },
  propertyDeclarationTypes = { enabled = false },
  functionLikeReturnTypes = { enabled = false },
  enumMemberValues = { enabled = false },
}

--- Wrap a server's upstream `root_dir` so it can decline to attach.
---
--- Upstream already knows how to find the project root, and how to stand down
--- in Deno projects; this only adds a second opinion on whether the server
--- should own the buffer at all. The base function is captured now, before
--- LazyVim merges the wrapper back into `vim.lsp.config`, so it cannot recurse.
---
--- @param server string
--- @param wanted fun(bufnr: integer, root: string): boolean
--- @return fun(bufnr: integer, on_dir: fun(root?: string))
local function attach_when(server, wanted)
  local base = vim.lsp.config[server].root_dir
  return function(bufnr, on_dir)
    local function gate(root)
      if root and wanted(bufnr, root) then
        on_dir(root)
      end
    end
    if type(base) == "function" then
      base(bufnr, gate)
    else
      gate(base or js.root(bufnr))
    end
  end
end

--- @param root string
--- @return boolean
local function pins_native_typescript(root)
  local ts = js.typescript(root)
  return ts ~= nil and ts.native
end

return {
  {
    "simrat39/rust-tools.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
  },

  {
    "kkoomen/vim-doge",
  },

  {
    "neovim/nvim-lspconfig",
    dependencies = {
      {
        "SmiteshP/nvim-navbuddy",
        dependencies = {
          "SmiteshP/nvim-navic",
          "MunifTanjim/nui.nvim",
        },
        opts = { lsp = { auto_attach = true } },
      },
    },
    opts = function(_, opts)
      local servers = opts.servers

      servers.sourcekit = {}

      -- Upstream root detection already keeps denols to Deno projects, and
      -- stands the TypeScript servers down in them.
      servers.denols = {}

      -- TypeScript 7's native server, run from whatever the repo pins. Kept
      -- under `tsc` rather than the `tsgo` alias, which nvim-lspconfig has
      -- deprecated for removal in 3.0.0.
      servers.tsc = {
        -- The binary always comes from the repo, so there is nothing for mason
        -- to install and nothing that could shadow the pinned version.
        mason = false,
        cmd = function(dispatchers, config)
          local ts = config and config.root_dir and js.typescript(config.root_dir)
          return vim.lsp.rpc.start({ ts and ts.cmd or "tsc", "--lsp", "--stdio" }, dispatchers)
        end,
        root_dir = attach_when("tsc", function(_, root)
          return pins_native_typescript(root)
        end),
        settings = {
          ["js/ts"] = { inlayHints = quiet_inlay_hints },
        },
      }

      -- vtsls covers everything else: repos on TypeScript 6 or older, whose
      -- `tsc` has no LSP mode, and repos with no local TypeScript at all, where
      -- vtsls falls back to its bundled copy.
      servers.vtsls = vim.tbl_deep_extend("force", servers.vtsls or {}, {
        root_dir = attach_when("vtsls", function(_, root)
          return not pins_native_typescript(root)
        end),
        settings = {
          typescript = { inlayHints = quiet_inlay_hints },
        },
      })

      -- Linting priority: oxlint > biome > eslint. oxlint needs no gate, since
      -- its own root detection already requires an oxlint config.
      servers.biome = {
        root_dir = attach_when("biome", function(bufnr)
          return js.linter(bufnr) == "biome"
        end),
      }
      servers.eslint = vim.tbl_deep_extend("force", servers.eslint or {}, {
        root_dir = attach_when("eslint", function(bufnr)
          return js.linter(bufnr) == "eslint"
        end),
      })

      servers.yamlls = {
        settings = {
          yaml = {
            keyOrdering = false,
          },
        },
      }

      servers.jsonls = {
        --- Hand json formatting to conform when the repo pins a formatter of
        --- its own, so oxfmt/biome settings win over the schema server's.
        on_attach = function(client, bufnr)
          if js.configures(bufnr, "oxfmt") or js.configures(bufnr, "biome") then
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
          end
        end,
      }
    end,
  },
}
