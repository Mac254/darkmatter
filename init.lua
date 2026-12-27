if vim.fn.has("nvim-0.11.2") == 0 then
  vim.api.nvim_echo({ { "Lovince IDE needs Neovim 0.11.2 or newer.\n", "ErrorMsg" } }, true, {})
  return
end

vim.loader.enable()
require("lovince.project").open_argument()
require("config.lazy")
