local state = require("darkmatter.state")

local M = { default = "darkmatter-dark" }

M.items = {
  { name = "darkmatter-dark", label = "Darkmatter Dark", background = "dark" },
  { name = "darkmatter-black", label = "Darkmatter Black", background = "dark" },
  { name = "darkmatter-light", label = "Darkmatter Light", background = "light" },
  { name = "tokyonight-storm", label = "Tokyo Night Storm", background = "dark" },
  { name = "tokyonight-night", label = "Tokyo Night", background = "dark" },
  { name = "tokyonight-moon", label = "Tokyo Night Moon", background = "dark" },
  { name = "tokyonight-day", label = "Tokyo Night Day", background = "light" },
  { name = "catppuccin-mocha", label = "Catppuccin Mocha", background = "dark" },
  { name = "catppuccin-macchiato", label = "Catppuccin Macchiato", background = "dark" },
  { name = "catppuccin-frappe", label = "Catppuccin Frappé", background = "dark" },
  { name = "catppuccin-latte", label = "Catppuccin Latte", background = "light" },
  { name = "vscode", label = "VS Code Dark+", background = "dark" },
  { name = "vscode", label = "VS Code Light+", background = "light", id = "vscode-light" },
  { name = "github_dark", label = "GitHub Dark", background = "dark" },
  { name = "github_dark_dimmed", label = "GitHub Dark Dimmed", background = "dark" },
  { name = "github_dark_high_contrast", label = "GitHub Dark High Contrast", background = "dark" },
  { name = "github_light", label = "GitHub Light", background = "light" },
  { name = "kanagawa-wave", label = "Kanagawa Wave", background = "dark" },
  { name = "kanagawa-dragon", label = "Kanagawa Dragon", background = "dark" },
  { name = "rose-pine-main", label = "Rosé Pine", background = "dark" },
  { name = "rose-pine-moon", label = "Rosé Pine Moon", background = "dark" },
  { name = "rose-pine-dawn", label = "Rosé Pine Dawn", background = "light" },
  { name = "gruvbox", label = "Gruvbox Dark", background = "dark" },
  { name = "gruvbox", label = "Gruvbox Light", background = "light", id = "gruvbox-light" },
  { name = "nightfox", label = "Nightfox", background = "dark" },
  { name = "carbonfox", label = "Carbonfox", background = "dark" },
  { name = "duskfox", label = "Duskfox", background = "dark" },
  { name = "nordfox", label = "Nordfox", background = "dark" },
  { name = "terafox", label = "Terafox", background = "dark" },
  { name = "dracula", label = "Dracula", background = "dark" },
  { name = "onedark", label = "One Dark", background = "dark" },
  { name = "nord", label = "Nord", background = "dark" },
  { name = "everforest", label = "Everforest Dark", background = "dark" },
  { name = "ayu-dark", label = "Ayu Dark", background = "dark" },
  { name = "ayu-mirage", label = "Ayu Mirage", background = "dark" },
  { name = "monokai-pro", label = "Monokai Pro", background = "dark" },
  { name = "night-owl", label = "Night Owl", background = "dark" },
  { name = "nordic", label = "Nordic", background = "dark" },
  { name = "solarized-osaka", label = "Solarized Osaka", background = "dark" },
  { name = "cyberdream", label = "Cyberdream", background = "dark" },
  { name = "moonfly", label = "Moonfly", background = "dark" },
}

local function id_of(item)
  return item.id or item.name
end

function M.all()
  local items = vim.deepcopy(M.items)
  local known = {}
  for _, item in ipairs(items) do
    known[item.name] = true
  end
  for _, path in ipairs(vim.fn.glob(vim.fn.stdpath("config") .. "/colors/*.lua", true, true)) do
    local name = vim.fn.fnamemodify(path, ":t:r")
    if not known[name] then
      items[#items + 1] = { name = name, label = name, custom = true }
    end
  end
  return items
end

function M.find(id)
  for _, item in ipairs(M.all()) do
    if id_of(item) == id then
      return item
    end
  end
end

function M.apply(id)
  local item = M.find(id)
  if not item then
    return false, "Unknown theme: " .. tostring(id)
  end
  if item.background then
    vim.o.background = item.background
  end
  return pcall(vim.cmd.colorscheme, item.name)
end

function M.current()
  return state.get("theme") or M.default
end

function M.load()
  local ok, message = M.apply(M.current())
  if ok then
    return
  end
  M.apply(M.default)
  vim.schedule(function()
    vim.notify("Could not load your theme, using the default.\n" .. message, vim.log.levels.WARN)
  end)
end

function M.save(id)
  local ok, message = M.apply(id)
  if not ok then
    return vim.notify(message, vim.log.levels.ERROR)
  end
  state.set("theme", id)
end

function M.pick()
  local current = M.current()
  local chosen
  local items = {}

  for _, item in ipairs(M.all()) do
    items[#items + 1] = { text = item.label .. " " .. id_of(item), theme = item }
  end

  Snacks.picker.pick({
    source = "darkmatter_themes",
    title = "Themes",
    items = items,
    layout = { preset = "vscode" },
    sort = { fields = { "score:desc", "idx" } },
    format = function(item)
      local active = id_of(item.theme) == current
      return {
        { active and "● " or "  ", "DiagnosticOk" },
        { Snacks.picker.util.align(item.theme.label, 28), "Normal" },
        { item.theme.custom and "custom" or item.theme.background, "Comment" },
      }
    end,
    on_change = function(_, item)
      if item then
        vim.schedule(function()
          if not chosen then
            M.apply(id_of(item.theme))
          end
        end)
      end
    end,
    confirm = function(picker, item)
      chosen = item and id_of(item.theme)
      picker:close()
    end,
    on_close = function()
      chosen = chosen or current
      vim.schedule(function()
        if chosen == current then
          M.apply(current)
        else
          M.save(chosen)
        end
      end)
    end,
  })
end

return M
