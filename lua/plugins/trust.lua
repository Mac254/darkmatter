local trust = require("darkmatter.trust")

return {
  { "stevearc/conform.nvim", opts = trust.guard("conform") },
  { "mfussenegger/nvim-lint", opts = trust.guard("lint") },
  { "mfussenegger/nvim-dap", optional = true, opts = trust.guard("dap") },
  { "stevearc/overseer.nvim", optional = true, opts = trust.guard("overseer") },
  {
    "coder/claudecode.nvim",
    optional = true,
    opts = function()
      require("darkmatter.instructions").guard()
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    optional = true,
    opts = { html = { comment = { conceal = false } } },
  },
}
