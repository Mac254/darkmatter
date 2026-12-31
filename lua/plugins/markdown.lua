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
      latex = { enabled = vim.fn.executable("utftex") == 1 or vim.fn.executable("latex2text") == 1 },
    },
  },
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = true, doc = { inline = true, float = true, max_width = 90, max_height = 30 } },
    },
  },
  {
    "iamcco/markdown-preview.nvim",
    optional = true,
    init = function()
      vim.g.mkdp_theme = vim.o.background
      vim.g.mkdp_page_title = "${name}"
      vim.g.mkdp_auto_close = 1
      vim.g.mkdp_preview_options = {
        disable_sync_scroll = 0,
        sync_scroll_type = "middle",
        hide_yaml_meta = 1,
        disable_filename = 1,
        katex = {},
        uml = {},
        maid = {},
      }
    end,
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = { linters_by_ft = { markdown = {} } },
  },
}
