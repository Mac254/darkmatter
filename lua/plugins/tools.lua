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
    end,
  },
}
