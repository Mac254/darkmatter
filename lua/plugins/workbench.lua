return {
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        preset = {
          header = "L O V I N C E   I D E",
          keys = {
            { icon = "\u{f002} ", key = "f", desc = "Open File", action = ":lua Snacks.picker.smart()" },
            { icon = "\u{f15b} ", key = "n", desc = "New File", action = ":ene | startinsert" },
            { icon = "\u{f07b} ", key = "p", desc = "Projects", action = ":lua Snacks.picker.projects()" },
            { icon = "\u{f1da} ", key = "r", desc = "Recent Files", action = ":lua Snacks.picker.recent()" },
            { icon = "\u{f0b0} ", key = "g", desc = "Search Workspace", action = ":lua Snacks.picker.grep()" },
            { icon = "\u{f0e2} ", key = "s", desc = "Restore Session", section = "session" },
            { icon = "\u{f12e} ", key = "x", desc = "Extensions", action = ":Lovince extensions" },
            { icon = "\u{f1fc} ", key = "t", desc = "Themes", action = ":Lovince themes" },
            { icon = "\u{f013} ", key = "c", desc = "Settings", action = ":Lovince settings" },
            { icon = "\u{f011} ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
      },
      picker = {
        sources = {
          files = { hidden = true },
          grep = { hidden = true },
          smart = { hidden = true },
        },
      },
    },
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    opts = {
      close_if_last_window = true,
      popup_border_style = "rounded",
      window = {
        position = "left",
        width = 34,
        mappings = {
          ["<LeftRelease>"] = {
            function(state)
              require("lovince.explorer").release(state)
            end,
            desc = "open",
          },
          ["<2-LeftMouse>"] = {
            function()
              require("lovince.explorer").double_click()
            end,
            desc = "open",
          },
        },
      },
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = { visible = true, hide_dotfiles = false, hide_gitignored = true },
      },
    },
  },
  { "akinsho/bufferline.nvim", enabled = false },
  {
    "folke/noice.nvim",
    opts = { presets = { lsp_doc_border = true } },
  },
  {
    "folke/which-key.nvim",
    opts = {
      win = { border = "rounded" },
      spec = { { "<leader>i", group = "ide" } },
    },
  },
  {
    "iamcco/markdown-preview.nvim",
    optional = true,
    build = function()
      require("lazy").load({ plugins = { "markdown-preview.nvim" } })
      vim.fn["mkdp#util#install_sync"](1)
    end,
  },
}
