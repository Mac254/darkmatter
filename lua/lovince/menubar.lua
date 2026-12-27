local menus = require("lovince.menus")

local M = {}

local expression = "%{%v:lua.require'lovince.menubar'.render()%}"
local menu_width = 62

local function is_editor(window)
  return vim.api.nvim_win_get_config(window).relative == "" and vim.bo[vim.api.nvim_win_get_buf(window)].buftype == ""
end

local function primary_window()
  local best, best_row, best_column
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_editor(window) then
      local row, column = unpack(vim.api.nvim_win_get_position(window))
      if not best or row < best_row or (row == best_row and column < best_column) then
        best, best_row, best_column = window, row, column
      end
    end
  end
  return best
end

local function breadcrumb()
  local path = vim.fn.expand("%:~:.")
  if path == "" then
    return ""
  end
  local parts = vim.split(path, "/", { trimempty = true })
  if #parts > 4 then
    parts = vim.list_extend({ "…" }, vim.list_slice(parts, #parts - 2))
  end
  return (table.concat(parts, " › "):gsub("%%", "%%%%"))
end

function M.render()
  local window = vim.api.nvim_get_current_win()
  local location = "%#LovinceBreadcrumb#" .. breadcrumb() .. "%* "
  if window ~= primary_window() then
    return " " .. location
  end
  if vim.api.nvim_win_get_width(window) < menu_width then
    return "%#LovinceMenu#%0@v:lua.LovinceMenuClick@ Menu %X%*%=%<" .. location
  end
  local labels = {}
  for index, menu in ipairs(menus.items) do
    labels[#labels + 1] = ("%%%d@v:lua.LovinceMenuClick@ %s %%X"):format(index, menu.label)
  end
  return "%#LovinceMenu#" .. table.concat(labels) .. "%*%=%<" .. location
end

function M.click(index)
  vim.schedule(function()
    if index == 0 then
      menus.pick()
    else
      menus.popup(index)
    end
  end)
end

function M.attach(window)
  if not vim.api.nvim_win_is_valid(window) then
    return
  end
  local current = vim.wo[window].winbar
  if is_editor(window) then
    if current ~= expression then
      vim.api.nvim_set_option_value("winbar", expression, { scope = "local", win = window })
    end
  elseif current == expression then
    vim.api.nvim_set_option_value("winbar", "", { scope = "local", win = window })
  end
end

function M.setup()
  _G.LovinceMenuClick = M.click

  local group = vim.api.nvim_create_augroup("lovince_menubar", { clear = true })
  local function colors()
    vim.api.nvim_set_hl(0, "LovinceMenu", { link = "Normal" })
    vim.api.nvim_set_hl(0, "LovinceBreadcrumb", { link = "Comment" })
  end
  colors()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "TermOpen" }, {
    group = group,
    callback = function()
      M.attach(vim.api.nvim_get_current_win())
    end,
  })
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    M.attach(window)
  end
end

return M
