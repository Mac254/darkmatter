if vim.fn.has("nvim-0.11.2") == 0 then
  vim.api.nvim_echo({ { "Darkmatter needs Neovim 0.11.2 or newer.\n", "ErrorMsg" } }, true, {})
  return
end

vim.loader.enable()
require("darkmatter.trust").prepare()
require("darkmatter.projects").open_argument()
require("config.lazy")
