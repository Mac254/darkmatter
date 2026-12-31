local creative = require("darkmatter.creative")

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "glsl", "wgsl" })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        glsl_analyzer = {},
        wgsl_analyzer = {},
      },
    },
  },
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      opts.sources = opts.sources or {}
      opts.sources.providers = opts.sources.providers or {}
      local snippets = opts.sources.providers.snippets or {}
      snippets.opts = snippets.opts or {}
      snippets.opts.search_paths = snippets.opts.search_paths or { vim.fn.stdpath("config") .. "/snippets" }
      table.insert(snippets.opts.search_paths, creative.snippets_folder())
      opts.sources.providers.snippets = snippets
    end,
  },
  {
    "darkmatter/creative",
    virtual = true,
    lazy = false,
    config = creative.setup,
  },
}
