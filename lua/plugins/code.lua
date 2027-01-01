local usages = {
  referencesCodeLens = { enabled = true, showOnAllFunctions = true },
  implementationsCodeLens = { enabled = true },
}

return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local eslint = opts.servers and opts.servers.eslint
      if type(eslint) == "table" then
        eslint.settings = vim.tbl_deep_extend("force", eslint.settings or {}, {
          workingDirectory = { mode = "location" },
          workingDirectories = { mode = "location" },
        })
      end
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      diagnostics = require("darkmatter.problems").config,
      inlay_hints = { enabled = false },
      codelens = { enabled = vim.lsp.codelens.enable == nil },
      servers = {
        ["*"] = { keys = { { "<a-p>", false }, { "<a-n>", false } } },
        vtsls = {
          settings = {
            typescript = vim.tbl_extend("error", { tsserver = { maxTsServerMemory = 4096 } }, usages),
            javascript = usages,
          },
        },
      },
    },
  },
  {
    "saghen/blink.cmp",
    opts = {
      sources = {
        default = { "lsp", "path", "snippets", "buffer", "project_words", "project_lines" },
        providers = {
          lsp = {
            fallbacks = { "project_words", "buffer" },
            transform_items = function(context, items)
              return require("darkmatter.usage").rank(context, items)
            end,
          },
          snippets = {
            should_show_items = function(context)
              return require("darkmatter.usage").allows_snippets(context)
            end,
          },
          project_words = {
            name = "Project",
            module = "darkmatter.usage.source",
            opts = { mode = "words" },
            score_offset = -2,
          },
          project_lines = {
            name = "Project",
            module = "darkmatter.usage.source",
            opts = { mode = "lines" },
          },
        },
      },
    },
  },
}
