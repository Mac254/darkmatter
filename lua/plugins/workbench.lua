local function folder_name(...)
  return require("darkmatter.folders").name(...)
end

return {
  {
    "folke/snacks.nvim",
    opts = {
      notifier = { margin = { top = 1, right = 1, bottom = 0 } },
      dashboard = {
        enabled = vim.g.darkmatter_app ~= 1,
        preset = {
          header = "D A R K M A T T E R",
          keys = {
            { icon = "\u{f002} ", key = "f", desc = "Open File", action = ":lua Snacks.picker.smart()" },
            { icon = "\u{f15b} ", key = "n", desc = "New File", action = ":ene | startinsert" },
            { icon = "\u{f07b} ", key = "p", desc = "Open Project", action = ":Darkmatter projects" },
            { icon = "\u{f07c} ", key = "o", desc = "Open Folder", action = ":Darkmatter folder" },
            { icon = "\u{f1da} ", key = "r", desc = "Recent Files", action = ":lua Snacks.picker.recent()" },
            { icon = "\u{f0b0} ", key = "g", desc = "Search Workspace", action = ":lua Snacks.picker.grep()" },
            { icon = "\u{f0e2} ", key = "l", desc = "Reopen Last Project", action = ":Darkmatter last" },
            { icon = "\u{f12e} ", key = "x", desc = "Extensions", action = ":Darkmatter extensions" },
            { icon = "\u{f1fc} ", key = "t", desc = "Themes", action = ":Darkmatter themes" },
            { icon = "\u{f013} ", key = "c", desc = "Settings", action = ":Darkmatter settings" },
            { icon = "\u{f011} ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
        sections = {
          { section = "header" },
          { section = "keys", padding = 1 },
          function()
            return require("darkmatter.projects").dashboard_items()
          end,
          function()
            local startup = Snacks.dashboard.sections.startup()
            local time = math.floor(Snacks.dashboard.lazy_stats.startuptime + 0.5)
            startup.text = { { "Ready in " .. time .. " ms", hl = "footer" } }
            startup.padding = { 0, 1 }
            return startup
          end,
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
      default_component_configs = {
        icon = {
          provider = function(...)
            return require("darkmatter.folders").provider(...)
          end,
        },
      },
      window = {
        position = "left",
        width = require("darkmatter.panels").size("explorer"),
        mappings = {
          ["<2-LeftMouse>"] = "none",
        },
      },
      git_status = {
        window = {
          mappings = {
            ["<cr>"] = {
              function(state)
                require("darkmatter.changes").open_from_list(state)
              end,
              desc = "show changes",
            },
          },
        },
        components = {
          name = folder_name,
          age = function(...)
            return require("darkmatter.changes").list_age(...)
          end,
        },
        renderers = {
          file = {
            { "indent" },
            { "icon" },
            {
              "container",
              content = {
                { "name", zindex = 10 },
                { "git_status", zindex = 10, align = "right" },
                { "age", zindex = 10, align = "right" },
              },
            },
          },
        },
      },
      filesystem = {
        components = { name = folder_name },
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = { visible = true, hide_dotfiles = false, hide_gitignored = true },
      },
    },
  },
  {
    "nvim-mini/mini.icons",
    opts = function(_, opts)
      return vim.tbl_deep_extend("force", opts, require("darkmatter.folders").picker_icons())
    end,
  },
  { "akinsho/bufferline.nvim", enabled = false },
  {
    "rcarriga/nvim-dap-ui",
    optional = true,
    config = function(_, opts)
      require("darkmatter.debugging").setup(opts)
    end,
  },
  {
    "folke/trouble.nvim",
    optional = true,
    opts = { modes = { diagnostics = { open_no_results = true, warn_no_results = false } } },
  },
  {
    "nvim-lualine/lualine.nvim",
    cond = vim.g.darkmatter_app ~= 1,
    opts = function(_, opts)
      opts.sections.lualine_b = {
        "branch",
        function()
          return require("darkmatter.commit").sync_text()
        end,
      }
      table.insert(opts.sections.lualine_x, 1, function()
        return require("darkmatter.busy").status()
      end)
    end,
  },
  {
    "lewis6991/gitsigns.nvim",
    opts = function(_, opts)
      local attach = opts.on_attach
      opts.on_attach = function(buffer)
        if attach then
          attach(buffer)
        end
        vim.keymap.set("n", "<leader>ghp", function()
          require("darkmatter.changes").peek()
        end, { buffer = buffer, desc = "Show this change" })
      end
      opts.current_line_blame = require("darkmatter.authors").enabled()
      opts.current_line_blame_opts = { delay = 300, virt_text_pos = "eol" }
      opts.current_line_blame_formatter = "    <author>, <author_time:%R> · <summary>"
      opts.current_line_blame_formatter_nc = "    Not committed yet"
    end,
  },
  {
    "folke/noice.nvim",
    opts = {
      presets = { lsp_doc_border = true },
      lsp = { progress = { enabled = false } },
      routes = vim.g.darkmatter_app == 1 and {
        { filter = { event = "msg_show", find = "Recovery completed" }, opts = { skip = true } },
        { filter = { event = "msg_show", find = "^Using swap file" }, opts = { skip = true } },
      } or nil,
    },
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
