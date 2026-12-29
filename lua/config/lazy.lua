local state = require("darkmatter.state")

state.prepare()

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.lazyvim_json = state.extensions_file
vim.g.lazyvim_picker = "snacks"
vim.g.lazyvim_explorer = "neo-tree"

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local result = vim
    .system({
      "git",
      "clone",
      "--filter=blob:none",
      "--branch=stable",
      "https://github.com/folke/lazy.nvim.git",
      lazypath,
    }, { text = true })
    :wait()
  if result.code ~= 0 then
    error("Darkmatter could not download its plugin manager:\n" .. result.stderr)
  end
end

vim.opt.rtp:prepend(lazypath)

local spec = {
  { "LazyVim/LazyVim", import = "lazyvim.plugins" },
  { import = "plugins" },
}

if state.has_user_plugins() then
  spec[#spec + 1] = { import = "user.plugins" }
end

require("lazy").setup({
  spec = spec,
  lockfile = state.lock_file,
  local_spec = false,
  defaults = { lazy = false, version = false },
  install = { colorscheme = { "habamax" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  ui = { border = "rounded" },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})

require("darkmatter").create_command()
