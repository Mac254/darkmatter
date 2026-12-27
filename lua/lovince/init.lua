local M = { version = "0.1.0", name = "Lovince IDE" }

function M.extensions()
  require("lovince.extensions").pick()
end

function M.themes()
  require("lovince.themes").pick()
end

function M.settings()
  require("lovince.user").pick()
end

function M.update()
  require("lovince.maintenance").update()
end

function M.health()
  vim.cmd.checkhealth("lovince")
end

function M.menu()
  require("lovince.menus").pick()
end

function M.about()
  vim.notify(M.name .. " " .. M.version .. "\nNeovim " .. tostring(vim.version()))
end

function M.with_module(module, feature, callback)
  local ok, loaded = pcall(require, module)
  if ok then
    return callback(loaded)
  end
  vim.notify("Install the " .. feature .. " extension first: :Lovince extensions", vim.log.levels.WARN)
end

M.commands = {
  extensions = M.extensions,
  themes = M.themes,
  settings = M.settings,
  update = M.update,
  health = M.health,
  menu = M.menu,
  about = M.about,
}

function M.setup()
  vim.api.nvim_create_user_command("Lovince", function(input)
    local name = input.args == "" and "menu" or input.args
    local command = M.commands[name]
    if not command then
      return vim.notify("Unknown command: " .. name, vim.log.levels.ERROR)
    end
    command()
  end, {
    nargs = "?",
    desc = M.name,
    complete = function(prefix)
      return vim.tbl_filter(function(name)
        return vim.startswith(name, prefix)
      end, vim.fn.sort(vim.tbl_keys(M.commands)))
    end,
  })

  require("lovince.menus").setup()
  require("lovince.toolbar").setup()
  require("lovince.tabs").setup()
  require("lovince.extensions").setup()
end

return M
