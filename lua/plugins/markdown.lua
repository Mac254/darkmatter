return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    optional = true,
    opts = {
      render_modes = require("darkmatter.direct").markdown_modes(),
      heading = {
        sign = false,
        icons = { "█ ", "▌ ", "▎ ", "• ", "◦ ", "· " },
        position = "inline",
        width = "full",
      },
      code = { sign = false, width = "full", border = "thin", left_pad = 2, right_pad = 2 },
      bullet = { icons = { "•", "◦", "▪", "▫" } },
      checkbox = { enabled = true, unchecked = { icon = "☐ " }, checked = { icon = "☑ " } },
      pipe_table = { preset = "round" },
      quote = { repeat_linebreak = true },
      win_options = { conceallevel = { rendered = 3 }, concealcursor = { rendered = "nc" } },
      anti_conceal = { enabled = false },
    },
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = { linters_by_ft = { markdown = {} } },
  },
}
