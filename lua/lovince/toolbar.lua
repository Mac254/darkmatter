local menus = require("lovince.menus")

local M = {}

local menus_width = 66
local buttons_width = 42

local function dap(name)
  return function()
    require("lovince").with_module("dap", "Debugger", function(module)
      module[name]()
    end)
  end
end

M.buttons = {
  { icon = "\u{f04b} Run", group = "LovinceToolbarRun", action = dap("continue") },
  { icon = "\u{f188}", action = dap("toggle_breakpoint") },
  {
    icon = "\u{f002}",
    action = function()
      Snacks.picker.grep()
    end,
  },
  {
    icon = "\u{f0db}",
    action = function()
      vim.cmd.vsplit()
    end,
  },
  {
    icon = "\u{f120}",
    action = function()
      Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
    end,
  },
  { icon = "\u{f075} Claude", action = require("lovince.claude").command("ClaudeCode") },
  {
    icon = "\u{f12e}",
    action = function()
      require("lovince").extensions()
    end,
  },
  {
    icon = "\u{f013}",
    action = function()
      require("lovince").settings()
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
    local group = index == vim.fn.tabpagenr() and "LovinceToolbarRun" or "LovinceToolbar"
    parts[#parts + 1] = ("%%#%s#%%%dT %d %%T"):format(group, index, index)
  end
  return table.concat(parts)
end

function M.render()
  local columns = vim.o.columns
  local left = {}
  if columns < menus_width then
    left[1] = "%0@v:lua.LovinceMenuClick@ Menu %X"
  else
    for index, menu in ipairs(menus.items) do
      left[#left + 1] = ("%%%d@v:lua.LovinceMenuClick@ %s %%X"):format(index, menu.label)
    end
  end

  local right = {}
  if columns >= menus_width + buttons_width then
    for index, button in ipairs(M.buttons) do
      right[#right + 1] = ("%%#%s#%%%d@v:lua.LovinceButtonClick@ %s  %%X"):format(
        button.group or "LovinceToolbar",
        index,
        button.icon
      )
    end
  end

  return table.concat({
    "%#LovinceToolbar# ",
    table.concat(left),
    "%=%#LovinceToolbarTitle#",
    escape(vim.fn.fnamemodify(vim.fn.getcwd(), ":t")),
    "%#LovinceToolbar#%=",
    pages(),
    table.concat(right),
  })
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
  _G.LovinceMenuClick = function(index)
    run(function()
      if index == 0 then
        menus.pick()
      else
        menus.popup(index)
      end
    end)
  end
  _G.LovinceButtonClick = function(index)
    run(M.buttons[index].action)
  end

  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require'lovince.toolbar'.render()"
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("lovince_toolbar", { clear = true }),
    pattern = "SnacksDashboardOpened",
    callback = function()
      vim.o.showtabline = 2
    end,
  })
end

return M
