local opt = vim.opt

opt.mouse = "a"
opt.mousemodel = "popup_setpos"
opt.mousemoveevent = true
opt.clipboard = vim.env.SSH_TTY and "" or "unnamedplus"
opt.selectmode = "mouse,key"
opt.keymodel = "startsel,stopsel"
opt.whichwrap:append("<>[]hl")

opt.relativenumber = false
opt.scrolloff = 8
opt.pumblend = 0
opt.showtabline = 2
opt.laststatus = 3
opt.listchars = { trail = "·", tab = "→ " }
opt.title = true
opt.titlestring = "%t — Darkmatter"

vim.g.lazyvim_prettier_needs_config = false

if vim.g.neovide then
  opt.guifont = "JetBrainsMono Nerd Font:h12"
  vim.g.neovide_padding_top = 8
  vim.g.neovide_padding_bottom = 4
  vim.g.neovide_padding_left = 8
  vim.g.neovide_padding_right = 8
  vim.g.neovide_cursor_animation_length = 0.05
  vim.g.neovide_cursor_trail_size = 0.3
  vim.g.neovide_scroll_animation_length = 0.2
end

require("darkmatter.user").load("options")
