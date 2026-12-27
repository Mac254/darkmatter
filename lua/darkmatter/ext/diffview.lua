return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>gv", "<cmd>DiffviewOpen<cr>", desc = "Compare changes" },
      { "<leader>gV", "<cmd>DiffviewClose<cr>", desc = "Close comparison" },
      { "<leader>ghf", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
    },
    opts = { enhanced_diff_hl = true },
  },
}
