local menus = require("darkmatter.menus")

local M = {}

local setting = "menu_names"
local view_click = 100

local function dap(name)
  return function()
    require("darkmatter").with_module("dap", "Debugger", function(module)
      module[name]()
    end)
  end
end

local function menu_action(label, name)
  return function()
    menus.action(label, name)()
  end
end

M.menu_button = {
  icon = "\u{f0c9}",
  title = "All Actions",
  about = "Searches everything Darkmatter can do.",
  shortcut = "Space m",
  action = menus.pick,
}

M.views = {
  {
    icon = "\u{f07b}",
    title = "Files",
    kind = "files",
    about = "Shows or hides the project files.",
    shortcut = "Ctrl+B",
    action = function(open)
      vim.cmd(open and "Neotree close" or "Neotree focus filesystem left")
    end,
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
    icon = "\u{f126}",
    title = "Changes",
    kind = "changes",
    badge = function()
      return require("darkmatter.commit").badge()
    end,
    about = "Shows or hides the files changed since the last commit.",
    shortcut = "Ctrl+Shift+G",
    action = function(open)
      vim.cmd(open and "Neotree close" or "Neotree focus git_status left")
    end,
  },
  {
    icon = "\u{f071}",
    title = "Problems",
    kind = "problems",
    about = "Shows or hides the errors and warnings.",
    shortcut = "Ctrl+Shift+M",
    action = menu_action("View", "Problems"),
  },
  {
    icon = "\u{f0ca}",
    title = "Outline",
    kind = "outline",
    about = "Shows or hides the functions and headings in this file.",
    shortcut = "Space c s",
    action = menu_action("View", "Outline"),
  },
  {
    icon = "\u{f0e8}",
    title = "Code Map",
    about = "Shows how the files in this project use each other.",
    shortcut = "Alt+M",
    action = function()
      require("darkmatter.map").open()
    end,
  },
  {
    icon = "\u{f120}",
    title = "Terminal",
    kind = "terminal",
    about = "Shows or hides the terminal. It keeps running.",
    shortcut = "Ctrl+`",
    action = function()
      Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
    end,
  },
  {
    icon = "\u{f075}",
    title = "Claude",
    kind = "claude",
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
}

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
    icon = "\u{f0db}",
    title = "Split",
    about = "Shows the file twice, side by side. Close a copy with its ×.",
    action = function()
      vim.cmd.vsplit()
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

local names = false

local function region(first, width, tip)
  return { first = first, last = first + width - 1, title = tip.title, about = tip.about, shortcut = tip.shortcut }
end

function M.open_views()
  local open = {}
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buffer = vim.api.nvim_win_get_buf(window)
    local filetype = vim.bo[buffer].filetype
    local kind = require("darkmatter.panels").kind_of(window)
    if kind == "explorer" then
      open[vim.b[buffer].neo_tree_source == "git_status" and "changes" or "files"] = true
    elseif kind then
      open[kind] = true
    elseif filetype == "trouble" then
      open.problems = true
    elseif filetype == "Outline" then
      open.outline = true
    end
  end
  return open
end

function M.menu_names()
  return require("darkmatter.state").get(setting) == true
end

function M.toggle_menu_names()
  names = not names
  require("darkmatter.state").set(setting, names or nil)
  vim.cmd.redrawtabline()
end

function M.text(button)
  local badge = button.badge and button.badge()
  return badge and button.icon .. " " .. badge or button.icon
end

local function icon_width(button)
  return vim.api.nvim_strwidth(M.text(button)) + 3
end

local function total(buttons)
  return vim.iter(buttons):fold(0, function(sum, button)
    return sum + icon_width(button)
  end)
end

local pressed

local function press(click)
  local length = require("darkmatter.motion").level().pulse / 3
  if length == 0 then
    return
  end
  pressed = click
  vim.cmd.redrawtabline()
  vim.defer_fn(function()
    if pressed == click then
      pressed = nil
      vim.cmd.redrawtabline()
    end
  end, math.floor(length))
end

local function draw(button, click, group)
  group = pressed == click and "DarkmatterPulse" or group
  return ("%%#%s#%%%d@v:lua.DarkmatterButtonClick@ %s  %%X"):format(group, click, M.text(button))
end

function M.render()
  local columns = vim.o.columns
  local regions = {}
  local at = 2
  local left = {}
  local function add(button)
    regions[#regions + 1] = region(at, icon_width(button), button)
    at = at + icon_width(button)
  end

  left[1] = draw(M.menu_button, 0, "DarkmatterToolbar")
  add(M.menu_button)
  local names_width = vim.iter(menus.items):fold(0, function(sum, menu)
    return sum + #menu.label + 2
  end)
  if names and columns >= at + names_width + total(M.views) then
    for index, menu in ipairs(menus.items) do
      left[#left + 1] = ("%%%d@v:lua.DarkmatterMenuClick@ %s %%X"):format(index, menu.label)
      regions[#regions + 1] = region(at, #menu.label + 2, { title = menu.label .. " Menu", about = menu.about })
      regions[#regions].menu = index
      at = at + #menu.label + 2
    end
  end
  if columns >= at + total(M.views) then
    local open = M.open_views()
    for index, view in ipairs(M.views) do
      local group = open[view.kind] and "DarkmatterToolbarOpen" or "DarkmatterToolbar"
      left[#left + 1] = draw(view, view_click + index, group)
      add(view)
    end
  end

  local right = {}
  if columns >= at + total(M.buttons) then
    at = columns + 1 - total(M.buttons)
    for index, button in ipairs(M.buttons) do
      right[index] = draw(button, index, button.group or "DarkmatterToolbar")
      add(button)
    end
  end

  M.regions = regions
  return table.concat({
    "%#DarkmatterToolbar# ",
    table.concat(left),
    "%#DarkmatterToolbar#%=%#DarkmatterToolbarTitle#%0@v:lua.DarkmatterProjectClick@ ",
    escape(vim.fn.fnamemodify(vim.fn.getcwd(), ":t")),
    require("darkmatter.trust").allows(vim.fn.getcwd()) and "" or " · only looking",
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
  if vim.g.darkmatter_app == 1 then
    return
  end
  _G.DarkmatterMenuClick = function(index)
    run(function()
      menus.popup(index)
    end)
  end
  _G.DarkmatterProjectClick = function()
    run(require("darkmatter").projects)
  end
  _G.DarkmatterButtonClick = function(index)
    press(index)
    local view = M.views[index - view_click]
    if view then
      return run(function()
        view.action(M.open_views()[view.kind])
      end)
    end
    run(index == 0 and M.menu_button.action or M.buttons[index].action)
  end

  names = M.menu_names()

  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require'darkmatter.toolbar'.render()"
  local group = vim.api.nvim_create_augroup("darkmatter_toolbar", { clear = true })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType", "TermOpen", "WinClosed", "WinEnter" }, {
    group = group,
    callback = vim.schedule_wrap(function()
      vim.cmd.redrawtabline()
    end),
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "SnacksDashboardOpened",
    callback = function()
      vim.o.showtabline = 2
    end,
  })
end

return M
