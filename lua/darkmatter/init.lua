local M = { version = require("darkmatter.release").read(), name = "Darkmatter" }

function M.extensions()
  require("darkmatter.extensions").pick()
end

function M.themes()
  if not require("darkmatter.app_ui").gallery("themes") then
    require("darkmatter.themes").pick()
  end
end

function M.settings()
  require("darkmatter.user").pick()
end

function M.layout()
  require("darkmatter.panels").reset_layout()
end

function M.update()
  require("darkmatter.maintenance").update()
end

function M.reload()
  require("darkmatter.reload").start()
end

function M.health()
  vim.cmd.checkhealth("darkmatter")
end

function M.menu()
  require("darkmatter.menus").pick()
end

function M.about()
  require("darkmatter.release").about()
end

function M.news()
  require("darkmatter.release").whats_new()
end

function M.with_module(module, feature, callback)
  local ok, loaded = pcall(require, module)
  if ok then
    return callback(loaded)
  end
  vim.notify("Install the " .. feature .. " extension first: :Darkmatter extensions", vim.log.levels.WARN)
end

function M.projects()
  require("darkmatter.projects").pick()
end

function M.folder()
  require("darkmatter.projects").browse()
end

function M.fonts()
  if not require("darkmatter.app_ui").gallery("fonts") then
    require("darkmatter.fonts").pick()
  end
end

function M.app()
  require("darkmatter.app_preview").toggle()
end

function M.app_address()
  require("darkmatter.app_preview").open({ ask = true })
end

function M.background()
  require("darkmatter.background").pick()
end

function M.last()
  require("darkmatter.projects").last()
end

M.commands = {
  projects = M.projects,
  folder = M.folder,
  last = M.last,
  extensions = M.extensions,
  themes = M.themes,
  fonts = M.fonts,
  app = M.app,
  ["app-address"] = M.app_address,
  background = M.background,
  settings = M.settings,
  layout = M.layout,
  update = M.update,
  reload = M.reload,
  health = M.health,
  menu = M.menu,
  about = M.about,
  news = M.news,
}

function M.create_command()
  vim.api.nvim_create_user_command("Darkmatter", function(input)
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
end

function M.setup()
  require("darkmatter.trust").setup()
  require("darkmatter.hidden").setup()
  require("darkmatter.instructions").setup()
  require("darkmatter.annotations").setup()
  require("darkmatter.readable").setup()
  require("darkmatter.speed").setup()
  require("darkmatter.menus").setup()
  require("darkmatter.toolbar").setup()
  require("darkmatter.app_ui").setup()
  require("darkmatter.app_session").setup()
  require("darkmatter.missing").setup()
  require("darkmatter.map").setup()
  require("darkmatter.motion").setup()
  require("darkmatter.busy").setup()
  require("darkmatter.tabs").setup()
  require("darkmatter.scroll").setup()
  require("darkmatter.panels").setup()
  require("darkmatter.panel_buttons").setup()
  require("darkmatter.account").setup()
  require("darkmatter.explorer").setup()
  require("darkmatter.projects").setup()
  require("darkmatter.background").setup()
  require("darkmatter.code").setup()
  require("darkmatter.usage").setup()
  require("darkmatter.problems").setup()
  require("darkmatter.commit").setup()
  require("darkmatter.practices").setup()
  require("darkmatter.git").setup()
  require("darkmatter.changes").setup()
  require("darkmatter.folders").setup()
  require("darkmatter.tips").setup()
  require("darkmatter.typing").setup()
  require("darkmatter.terminal").setup()
  require("darkmatter.reading").setup()
  require("darkmatter.app_preview").setup()
  require("darkmatter.html_preview").setup()
  require("darkmatter.extensions").setup()
  require("darkmatter.release").setup()
end

return M
