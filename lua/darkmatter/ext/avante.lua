return {
  { import = "lazyvim.plugins.extras.ai.avante" },
  {
    "yetone/avante.nvim",
    build = "bash build.sh $(grep -oE '[0-9]+[.][0-9]+[.][0-9]+' lua/avante/version.lua | head -1)",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "ColinKennedy/mega.logging",
      "ColinKennedy/mega.cmdparse",
    },
    opts = { provider = "claude" },
  },
}
