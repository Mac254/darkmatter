local slow_to_start = { "ruby", "eruby", "kotlin", "cs", "fsharp" }

return {
  {
    "mason-org/mason.nvim",
    opts = { registries = { "lua:darkmatter.registry", "github:mason-org/mason-registry" } },
  },
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      for _, filetype in ipairs(slow_to_start) do
        local formatters = opts.formatters_by_ft[filetype]
        if formatters then
          formatters.timeout_ms = 15000
        end
      end
      opts.formatters = opts.formatters or {}
      opts.formatters.ktlint = {
        args = { "--format", "--stdin", "--stdin-path", "$FILENAME", "--log-level=none" },
        exit_codes = { 0, 1 },
      }
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local kotlin = opts.servers.kotlin_language_server
      if not kotlin then
        return
      end
      local cache = vim.fn.stdpath("cache") .. "/kotlin"
      vim.fn.mkdir(cache, "p")
      kotlin.init_options = { storagePath = cache }
      local home = require("darkmatter.java").home(11, 23)
      if home then
        kotlin.cmd_env = { JAVA_HOME = home }
      end
    end,
  },
}
