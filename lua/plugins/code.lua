local usages = {
  referencesCodeLens = { enabled = true, showOnAllFunctions = true },
  implementationsCodeLens = { enabled = true },
}

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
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
}
