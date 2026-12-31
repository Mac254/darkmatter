return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("darkmatter.themes").load()
      end,
      news = { lazyvim = false, neovim = false },
    },
  },
  { "folke/tokyonight.nvim", lazy = false, priority = 1000 },
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  { "Mofiqul/vscode.nvim", lazy = true },
  { "projekt0n/github-nvim-theme", name = "github-theme", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
  { "ellisonleao/gruvbox.nvim", lazy = true },
  { "EdenEast/nightfox.nvim", lazy = true },
  { "Mofiqul/dracula.nvim", lazy = true },
  { "navarasu/onedark.nvim", lazy = true },
  { "gbprod/nord.nvim", lazy = true },
  { "sainnhe/everforest", lazy = true },
  { "Shatur/neovim-ayu", lazy = true },
  { "loctvl842/monokai-pro.nvim", lazy = true },
  { "oxfist/night-owl.nvim", lazy = true },
  { "AlexvZyl/nordic.nvim", lazy = true },
  { "craftzdog/solarized-osaka.nvim", lazy = true, opts = { transparent = false } },
  { "scottmckendry/cyberdream.nvim", lazy = true },
  { "bluz71/vim-moonfly-colors", name = "moonfly", lazy = true },
}
