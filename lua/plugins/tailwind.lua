local tailwind = require("darkmatter.tailwind")

return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local server = opts.servers and opts.servers.tailwindcss
      if type(server) ~= "table" then
        return
      end
      server.settings = vim.tbl_deep_extend("force", server.settings or {}, tailwind.settings())
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("darkmatter_tailwind", { clear = true }),
        callback = tailwind.show_colours,
      })
    end,
  },
  {
    "nvim-mini/mini.hipatterns",
    optional = true,
    opts = {
      tailwind = {
        enabled = vim.lsp.document_color == nil,
        ft = tailwind.filetypes,
        style = "compact",
      },
    },
  },
}
