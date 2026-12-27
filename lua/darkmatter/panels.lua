local state = require("darkmatter.state")

local M = {}

local defaults = { explorer = 34, terminal = 0.4, side = 0.35 }
local highlight = "WinSeparator:DarkmatterDivider"

local keys = {}
for _, name in ipairs({ "MouseMove", "LeftMouse", "2-LeftMouse", "LeftDrag", "LeftRelease", "2-LeftRelease" }) do
  keys[vim.keycode("<" .. name .. ">")] = name
end

local lit = {}
local drag
local left_terminal = { window = 0, at = 0 }

local function kind_of(window)
  if vim.bo[vim.api.nvim_win_get_buf(window)].filetype == "neo-tree" then
    return vim.w[window].neo_tree_position ~= "current" and "explorer" or nil
  end
  local position = (vim.w[window].snacks_win or {}).position
  return ({ bottom = "terminal", right = "side" })[position]
end

local function docked_windows()
  return vim.tbl_filter(function(window)
    return vim.api.nvim_win_get_config(window).relative == ""
  end, vim.api.nvim_tabpage_list_wins(0))
end

local function status_row()
  return vim.o.lines - vim.o.cmdheight - 1
end

function M.find(boxes, row, column, bottom)
  local vertical, horizontal = {}, {}
  local on_vertical, on_horizontal = false, false
  for _, box in ipairs(boxes) do
    if column == box.column + box.width then
      vertical[#vertical + 1] = box.window
      on_vertical = on_vertical or (row >= box.row and row < box.row + box.height)
    end
    if row == box.row + box.height and row < bottom then
      horizontal[#horizontal + 1] = box.window
      on_horizontal = on_horizontal or (column >= box.column and column < box.column + box.width)
    end
  end
  if on_vertical then
    return { direction = "vertical", windows = vertical }
  end
  if on_horizontal then
    return { direction = "horizontal", windows = horizontal }
  end
end

local function under_mouse()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= 0 and vim.api.nvim_win_get_config(mouse.winid).relative ~= "" then
    return nil
  end
  local boxes = vim.tbl_map(function(window)
    local position = vim.api.nvim_win_get_position(window)
    return {
      window = window,
      row = position[1],
      column = position[2],
      width = vim.api.nvim_win_get_width(window),
      height = vim.api.nvim_win_get_height(window),
    }
  end, docked_windows())
  return M.find(boxes, mouse.screenrow - 1, mouse.screencol - 1, status_row())
end

local function without_divider(value)
  return table.concat(
    vim.tbl_filter(function(part)
      return part ~= "" and part ~= highlight
    end, vim.split(value, ",")),
    ","
  )
end

local function clear()
  for window, original in pairs(lit) do
    if vim.api.nvim_win_is_valid(window) then
      vim.wo[window][0].winhighlight = original
    end
  end
  lit = {}
  for _, window in ipairs(docked_windows()) do
    local value = vim.wo[window].winhighlight
    if value:find(highlight, 1, true) then
      vim.wo[window][0].winhighlight = without_divider(value)
    end
  end
end

local function light(divider)
  local wanted = divider and divider.windows or {}
  if #wanted == vim.tbl_count(lit) and vim.iter(wanted):all(function(window)
    return lit[window] ~= nil
  end) then
    return
  end
  clear()
  for _, window in ipairs(wanted) do
    local original = without_divider(vim.wo[window].winhighlight)
    local parts = vim.tbl_filter(function(part)
      return part ~= "" and not vim.startswith(part, "WinSeparator:")
    end, vim.split(original, ","))
    parts[#parts + 1] = highlight
    lit[window] = original
    vim.wo[window][0].winhighlight = table.concat(parts, ",")
  end
end

local function size_of(window, kind)
  return kind == "terminal" and vim.api.nvim_win_get_height(window) or vim.api.nvim_win_get_width(window)
end

local function resize(window, kind, size)
  if kind == "terminal" then
    local cells = size < 1 and math.floor(vim.o.lines * size) or size
    vim.api.nvim_win_set_height(window, math.min(cells, vim.o.lines - 10))
  else
    local cells = size < 1 and math.floor(vim.o.columns * size) or size
    vim.api.nvim_win_set_width(window, math.min(cells, vim.o.columns - 20))
  end
end

local function sizes()
  local result = {}
  for _, window in ipairs(docked_windows()) do
    local kind = kind_of(window)
    if kind then
      result[kind] = size_of(window, kind)
    end
  end
  return result
end

function M.size(kind)
  return (state.get("panels") or {})[kind] or defaults[kind]
end

local function remember(before)
  local saved = state.get("panels") or {}
  local changed = false
  for kind, size in pairs(sizes()) do
    if before[kind] and before[kind] ~= size then
      saved[kind] = size
      changed = true
    end
  end
  if changed then
    state.set("panels", saved)
  end
end

local function reset(divider)
  local saved = state.get("panels") or {}
  local found = false
  for _, window in ipairs(docked_windows()) do
    local kind = kind_of(window)
    local direction = kind == "terminal" and "horizontal" or "vertical"
    local edge = vim.tbl_contains(divider.windows, window)
    if kind == "terminal" or kind == "side" then
      local position = vim.api.nvim_win_get_position(window)
      edge = vim.iter(divider.windows):any(function(other)
        local origin = vim.api.nvim_win_get_position(other)
        if kind == "terminal" then
          return origin[1] + vim.api.nvim_win_get_height(other) + 1 == position[1]
        end
        return origin[2] + vim.api.nvim_win_get_width(other) + 1 == position[2]
      end)
    end
    if kind and edge and direction == divider.direction then
      resize(window, kind, defaults[kind])
      saved[kind] = nil
      found = true
    end
  end
  if found then
    state.set("panels", next(saved) and saved or nil)
  else
    vim.cmd((divider.direction == "vertical" and "horizontal" or "vertical") .. " wincmd =")
  end
end

function M.swallow_release()
  drag = { sizes = {}, swallow = true }
end

local function finish()
  local finished = drag
  drag = nil
  if not finished then
    return
  end
  vim.schedule(function()
    remember(finished.sizes)
    light(under_mouse())
    if finished.typing and vim.api.nvim_win_is_valid(finished.window) then
      vim.api.nvim_set_current_win(finished.window)
      vim.cmd.startinsert()
    end
  end)
  return finished.swallow and "" or nil
end

local function begin(before)
  local window = vim.api.nvim_get_current_win()
  local just_left = left_terminal.window == window and vim.uv.now() - left_terminal.at < 100
  drag = {
    sizes = before,
    window = window,
    typing = just_left or vim.api.nvim_get_mode().mode == "t",
  }
end

local handlers = {
  MouseMove = function()
    if not drag then
      light(under_mouse())
    end
  end,
  LeftMouse = function()
    local divider = under_mouse()
    drag = nil
    if divider then
      light(divider)
      begin(sizes())
    elseif vim.fn.getmousepos().screenrow - 1 == status_row() then
      drag = { fixed = true, sizes = {} }
    end
  end,
  ["2-LeftMouse"] = function()
    local divider = under_mouse()
    if divider then
      begin({})
      drag.swallow = true
      vim.schedule(function()
        reset(divider)
        light(under_mouse())
      end)
      return ""
    end
  end,
  LeftDrag = function()
    if drag and drag.fixed then
      return ""
    end
  end,
  LeftRelease = finish,
  ["2-LeftRelease"] = finish,
}

local function colors()
  local accent = vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg
  vim.api.nvim_set_hl(0, "DarkmatterDivider", { fg = accent, bold = true })
end

function M.setup()
  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_panels", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = group,
    pattern = "t:nt",
    callback = function()
      left_terminal = { window = vim.api.nvim_get_current_win(), at = vim.uv.now() }
    end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = vim.schedule_wrap(function()
      local saved = state.get("panels") or {}
      for _, window in ipairs(docked_windows()) do
        local kind = kind_of(window)
        if kind and saved[kind] and not vim.w[window].darkmatter_sized then
          vim.w[window].darkmatter_sized = true
          resize(window, kind, saved[kind])
        end
      end
    end),
  })
  vim.on_key(function(key, typed)
    local handler = handlers[keys[key] or keys[typed]]
    if not handler then
      return
    end
    local ok, result = pcall(handler)
    if ok then
      return result
    end
  end, vim.api.nvim_create_namespace("darkmatter_panels"))
end

return M
