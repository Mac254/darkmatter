local practices = require("darkmatter.practices")

local default_oxlint = vim.fn.stdpath("config") .. "/assets/rules/oxlint.json"

local function installed(language)
  return require("darkmatter.extensions").installed()["lazyvim.plugins.extras.lang." .. language]
end

return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      if installed("rust") then
        table.insert(opts.ensure_installed, "rust-analyzer")
      end
    end,
  },
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      if installed("go") then
        opts.linters.golangcilint = {
          condition = function(context)
            return practices.has_own("go", context.filename) ~= nil
          end,
        }
      end
      if installed("php") then
        local base = require("lint.linters.phpcs")
        local args = vim.deepcopy(base.args)
        table.insert(args, 1, function()
          local own = practices.has_own("php", vim.api.nvim_buf_get_name(0))
          return own and "--standard=" .. own or "--standard=PSR12"
        end)
        opts.linters.phpcs = vim.tbl_extend("force", base, {
          args = args,
          condition = function(context)
            return practices.enabled() or practices.has_own("php", context.filename) ~= nil
          end,
          parser = function(output, buffer)
            local found = base.parser(output, buffer)
            return practices.has_own("php", vim.api.nvim_buf_get_name(buffer)) and found or practices.as_warnings(found)
          end,
        })
      end
    end,
  },
  {
    "mrcjkb/rustaceanvim",
    optional = true,
    opts = {
      server = {
        settings = function(root, defaults)
          local loaded = require("rustaceanvim.config.server").load_rust_analyzer_settings(root, {
            default_settings = defaults,
          })
          return practices.rust_settings(root, loaded)
        end,
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local servers = opts.servers
      servers.vtsls = vim.tbl_deep_extend("force", servers.vtsls or {}, {
        settings = {
          ["js/ts"] = { implicitProjectConfig = { strict = practices.enabled(), strictNullChecks = true } },
        },
      })
      if installed("typescript") then
        servers.oxlint = {
          root_dir = function(buffer, start)
            local root = practices.oxlint_root(vim.api.nvim_buf_get_name(buffer))
            if root then
              start(root)
            end
          end,
          before_init = function(params, config)
            config.settings = vim.tbl_extend("force", config.settings or {}, {
              configPath = not practices.has_own("oxlint", config.root_dir) and default_oxlint or nil,
              typeAware = vim.fn.executable("tsgolint") == 1 or nil,
            })
            params.initializationOptions = { settings = config.settings }
          end,
        }
      end
      if installed("python") then
        servers.ruff = vim.tbl_deep_extend("force", servers.ruff or {}, {
          before_init = function(params, config)
            params.initializationOptions = practices.python_options(config.root_dir, params.initializationOptions)
          end,
        })
      end
      if installed("go") then
        servers.gopls = vim.tbl_deep_extend("force", servers.gopls or {}, {
          settings = { gopls = {} },
          before_init = function(_, config)
            config.settings.gopls = practices.go_settings(config.root_dir, config.settings).gopls
          end,
        })
      end
      if installed("clangd") and practices.enabled() then
        servers.clangd = vim.tbl_deep_extend("force", servers.clangd or {}, {
          init_options = { fallbackFlags = { "-Wall", "-Wextra" } },
        })
      end
    end,
  },
}
