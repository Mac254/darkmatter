local menus = require("darkmatter.menus")

local M = {}

local menus_width = 66
local buttons_width = 42

local function dap(name)
  return function()
    require("darkmatter").with_module("dap", "Debugger", function(module)
      module[name]()
    end)
  end
end

M.buttons = {
  {
    icon = "\u{f04b} Run",
    title = "Run",
    about = "Starts debugging, or continues to the next breakpoint.",
    shortcut = "F5",
    group = "DarkmatterToolbarRun",
    action = dap("continue"),
  },
  {
    icon = "\u{f188}",
    title = "Breakpoint",
    about = "Pauses the program at this line when debugging.",
    shortcut = "F9",
    action = dap("toggle_breakpoint"),
  },
  {
    icon = "\u{f002}",
    title = "Search",
    about = "Finds text in every file of the project.",
    shortcut = "Ctrl+Shift+F",
    action = function()
      Snacks.picker.grep()
    end,
  },
  {
    icon = "\u{f0db}",
    title = "Split",
    about = "Shows the file twice, side by side. Close a copy with its ×.",
    action = function()
      vim.cmd.vsplit()
    end,
  },
  {
    icon = "\u{f120}",
    title = "Terminal",
    about = "Shows or hides the terminal.",
    shortcut = "Ctrl+`",
    action = function()
      Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
    end,
  },
  {
    icon = "\u{f075} Claude",
    title = "Claude",
    about = "Shows or hides Claude. Select code first to share it.",
    shortcut = "Alt+C",
    action = require("darkmatter.claude").command("ClaudeCode"),
  },
  {
    icon = "\u{f12e}",
    title = "Extensions",
    about = "Adds or removes languages and tools.",
    shortcut = "Space i x",
    action = function()
      require("darkmatter").extensions()
    end,
  },
  {
    icon = "\u{f013}",
    title = "Settings",
    about = "Opens your own settings files.",
    shortcut = "Space i s",
    action = function()
      require("darkmatter").settings()
    end,
  },
}

local function escape(text)
  return (text:gsub("%%", "%%%%"))
end

local function pages()
  local count = vim.fn.tabpagenr("$")
  if count == 1 then
    return ""
  end
  local parts = {}
  for index = 1, count do
    local group = index == vim.fn.tabpagenr() and "DarkmatterToolbarRun" or "DarkmatterToolbar"
    parts[#parts + 1] = ("%%#%s#%%%dT %d %%T"):format(group, index, index)
  end
  return table.concat(parts)
end

M.regions = {}

local function region(first, width, tip)
  return { first = first, last = first + width - 1, title = tip.title, about = tip.about, shortcut = tip.shortcut }
end

function M.render()
  local columns = vim.o.columns
  local regions = {}
  local at = 2
  local left = {}
  if columns < menus_width then
    left[1] = "%0@v:lua.DarkmatterMenuClick@ Menu %X"
  else
    for index, menu in ipairs(menus.items) do
      left[#left + 1] = ("%%%d@v:lua.DarkmatterMenuClick@ %s %%X"):format(index, menu.label)
      regions[#regions + 1] = region(at, #menu.label + 2, { title = menu.label .. " Menu", about = menu.about })
      regions[#regions].menu = index
      at = at + #menu.label + 2
    end
  end

  local right = {}
  if columns >= menus_width + buttons_width then
    at = columns + 1
    for index = #M.buttons, 1, -1 do
      local width = vim.api.nvim_strwidth(M.buttons[index].icon) + 3
      at = at - width
      regions[#regions + 1] = region(at, width, M.buttons[index])
    end
    for index, button in ipairs(M.buttons) do
      right[#right + 1] = ("%%#%s#%%%d@v:lua.DarkmatterButtonClick@ %s  %%X"):format(
        button.group or "DarkmatterToolbar",
        index,
        button.icon
      )
    end
  end

  M.regions = regions
  return table.concat({
    "%#DarkmatterToolbar# ",
    table.concat(left),
    "%=%#DarkmatterToolbarTitle#%0@v:lua.DarkmatterProjectClick@ ",
    escape(vim.fn.fnamemodify(vim.fn.getcwd(), ":t")),
    " %X%#DarkmatterToolbar#%=",
    pages(),
    table.concat(right),
  })
end

function M.menu_at(column)
  for _, area in ipairs(M.regions) do
    if area.menu and column >= area.first and column <= area.last then
      return area.menu
    end
  end
end

local function run(action)
  vim.schedule(function()
    local ok, message = pcall(action)
    if not ok then
      vim.notify(message, vim.log.levels.ERROR)
    end
  end)
end

function M.setup()
  _G.DarkmatterMenuClick = function(index)
    run(function()
      if index == 0 then
        menus.pick()
      else
        menus.popup(index)
      end
    end)
  end
  _G.DarkmatterProjectClick = function()
    run(require("darkmatter").projects)
  end
  _G.DarkmatterButtonClick = function(index)
    run(M.buttons[index].action)
  end

  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require'darkmatter.toolbar'.render()"
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("darkmatter_toolbar", { clear = true }),
    pattern = "SnacksDashboardOpened",
    callback = function()
      vim.o.showtabline = 2
    end,
  })
end

return M
