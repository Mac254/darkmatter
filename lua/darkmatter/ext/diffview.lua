return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>ghf", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>ghf", ":DiffviewFileHistory<cr>", mode = "x", desc = "History of these lines" },
    },
    opts = {
      enhanced_diff_hl = true,
      view = {
        default = { winbar_info = true },
        file_history = { winbar_info = true },
        merge_tool = { layout = "diff3_mixed", winbar_info = true },
      },
      file_panel = { win_config = { width = 34 } },
    },
  },
}
