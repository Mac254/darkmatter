local state = require("darkmatter.state")

local M = {}

local defaults = {
  explorer = { side = "left", width = 34, height = 0.3 },
  terminal = { side = "bottom", width = 0.4, height = 0.4 },
  claude = { side = "right", width = 0.35, height = 0.4 },
}
local names = { explorer = "Explorer", terminal = "Terminal", claude = "Claude" }
local split_for = { left = "left", right = "right", top = "above", bottom = "below" }
local highlight = "WinSeparator:DarkmatterDivider"

local keys = {}
for _, name in ipairs({ "MouseMove", "LeftMouse", "2-LeftMouse", "LeftDrag", "LeftRelease", "2-LeftRelease" }) do
  keys[vim.keycode("<" .. name .. ">")] = name
end

local deliberate = 0.15

local lit = {}
local drag
local left_terminal = { window = 0, at = 0 }

function M.kind_of(window)
  local buffer = vim.api.nvim_win_get_buf(window)
  if vim.bo[buffer].filetype == "neo-tree" then
    return vim.b[buffer].neo_tree_position ~= "current" and "explorer" or nil
  end
  if vim.bo[buffer].buftype == "terminal" and split_for[(vim.w[window].snacks_win or {}).position] then
    return require("darkmatter.panel_buttons").is_claude(buffer) and "claude" or "terminal"
  end
end

local kind_of = M.kind_of

local function side_of(window)
  local position = vim.w[window].darkmatter_side or (vim.w[window].snacks_win or {}).position
  return position or defaults.explorer.side
end

local function dimension(side)
  return (side == "left" or side == "right") and "width" or "height"
end

local function project_panels()
  return vim.g.darkmatter_app == 1 and (state.get("project_panels") or {})[vim.fn.getcwd()]
end

local function saved_panels()
  local saved = project_panels() or state.get("panels") or {}
  return vim.iter(saved):fold({}, function(result, kind, value)
    if type(value) == "table" then
      result[kind] = value
    end
    return result
  end)
end

local function save_panels(saved)
  if vim.g.darkmatter_app == 1 then
    local projects = state.get("project_panels") or {}
    projects[vim.fn.getcwd()] = next(saved) and saved or nil
    return state.set("project_panels", next(projects) and projects or nil)
  end
  state.set("panels", next(saved) and saved or nil)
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
  local divider = M.find(boxes, mouse.screenrow - 1, mouse.screencol - 1, status_row())
  if divider then
    divider.at = (divider.direction == "vertical" and mouse.screencol or mouse.screenrow) - 1
  end
  return divider
end

M.divider_under_mouse = under_mouse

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

local function size_of(window)
  local vertical = dimension(side_of(window)) == "width"
  return vertical and vim.api.nvim_win_get_width(window) or vim.api.nvim_win_get_height(window)
end

local function to_cells(side, size)
  local total = dimension(side) == "width" and vim.o.columns or vim.o.lines
  local cells = size < 1 and math.floor(total * size) or size
  return math.min(cells, total - (dimension(side) == "width" and 20 or 10))
end

local function resize(window, size)
  local side = side_of(window)
  local cmdheight = vim.o.cmdheight
  if dimension(side) == "width" then
    vim.api.nvim_win_set_width(window, to_cells(side, size))
  else
    vim.api.nvim_win_set_height(window, to_cells(side, size))
  end
  vim.o.cmdheight = cmdheight
  vim.w[window].darkmatter_size = size
end

local function settle()
  for _, window in ipairs(docked_windows()) do
    if kind_of(window) then
      resize(window, vim.w[window].darkmatter_size or size_of(window))
    end
  end
end

M.settle = settle

local function sizes()
  local result = {}
  for _, window in ipairs(docked_windows()) do
    if kind_of(window) then
      result[window] = size_of(window)
    end
  end
  return result
end

function M.size(kind, side)
  local name = dimension(side or defaults[kind].side)
  return (saved_panels()[kind] or {})[name] or defaults[kind][name]
end

local function remember(before)
  local saved = saved_panels()
  local changed = false
  for window, size in pairs(sizes()) do
    if before[window] and before[window] ~= size then
      local kind = kind_of(window)
      saved[kind] = saved[kind] or {}
      saved[kind][dimension(side_of(window))] = size
      vim.w[window].darkmatter_size = size
      changed = true
    end
  end
  if changed then
    save_panels(saved)
  end
end

local function inner_edge(window)
  local position = vim.api.nvim_win_get_position(window)
  local side = side_of(window)
  if side == "left" then
    return position[2] + vim.api.nvim_win_get_width(window)
  elseif side == "right" then
    return position[2] - 1
  elseif side == "top" then
    return position[1] + vim.api.nvim_win_get_height(window)
  end
  return position[1] - 1
end

local function reset(divider)
  local saved = saved_panels()
  local wanted = divider.direction == "vertical" and "width" or "height"
  local found = false
  for _, window in ipairs(docked_windows()) do
    local kind = kind_of(window)
    if kind and dimension(side_of(window)) == wanted and inner_edge(window) == divider.at then
      resize(window, defaults[kind][wanted])
      if saved[kind] then
        saved[kind][wanted] = nil
        saved[kind] = next(saved[kind]) and saved[kind] or nil
      end
      found = true
    end
  end
  if found then
    save_panels(saved)
  else
    vim.cmd((divider.direction == "vertical" and "horizontal" or "vertical") .. " wincmd =")
  end
end

local function neighbour(window, side)
  return vim.iter(docked_windows()):find(function(other)
    return other ~= window and kind_of(other) and side_of(other) == side
  end)
end

local function place(window, side)
  local equal = vim.o.equalalways
  local beside = neighbour(window, side)
  vim.o.equalalways = false
  if beside then
    vim.api.nvim_win_set_config(window, { split = dimension(side) == "width" and "below" or "right", win = beside })
  else
    vim.api.nvim_win_set_config(window, { split = split_for[side], win = -1 })
  end
  vim.o.equalalways = equal
  vim.w[window].darkmatter_side = side
  if beside then
    vim.w[window].darkmatter_size = vim.w[beside].darkmatter_size or size_of(beside)
  else
    vim.w[window].darkmatter_size = M.size(kind_of(window), side)
  end
  settle()
  if beside then
    local measure = dimension(side) == "width" and "height" or "width"
    local both = vim.api["nvim_win_get_" .. measure](window) + vim.api["nvim_win_get_" .. measure](beside)
    vim.api["nvim_win_set_" .. measure](window, math.floor(both / 2))
  end
end

function M.move(window, side)
  if side_of(window) == side then
    return
  end
  local kind = kind_of(window)
  place(window, side)
  local saved = saved_panels()
  saved[kind] = saved[kind] or {}
  saved[kind].side = side
  save_panels(saved)
  local where = (side == "left" or side == "right") and "on the " .. side or "at the " .. side
  vim.notify(("%s is now %s. To undo, choose Reset Layout in All Actions."):format(names[kind], where))
end

function M.reset_layout()
  save_panels({})
  for _, window in ipairs(docked_windows()) do
    local kind = kind_of(window)
    if kind then
      place(window, defaults[kind].side)
    end
  end
end

function M.side_at(x, y)
  local distances = { left = x, right = 1 - x, top = y, bottom = 1 - y }
  local nearest
  for _, side in ipairs({ "left", "right", "bottom", "top" }) do
    if distances[side] < 0.3 and (not nearest or distances[side] < distances[nearest]) then
      nearest = side
    end
  end
  return nearest
end

function M.is_deliberate(start, mouse, header)
  local across = math.abs(mouse.column - start.column) / vim.o.columns
  local down = math.abs(mouse.row - start.row) / vim.o.lines
  if across < deliberate and down < deliberate then
    return false
  end
  local on_header = math.abs(mouse.row - start.row) <= 1
    and mouse.column >= header.first
    and mouse.column <= header.last
  return not on_header
end

local preview

local function hide_preview()
  if preview and vim.api.nvim_win_is_valid(preview) then
    vim.api.nvim_win_close(preview, true)
  end
  preview = nil
end

local function drop_area(window, side)
  local rows = status_row() - 1
  local beside = neighbour(window, side)
  if beside then
    local position = vim.api.nvim_win_get_position(beside)
    local width, height = vim.api.nvim_win_get_width(beside), vim.api.nvim_win_get_height(beside)
    if dimension(side) == "width" then
      local half = math.floor(height / 2)
      return { row = position[1] + height - half, col = position[2], width = width, height = half }
    end
    local half = math.floor(width / 2)
    return { row = position[1], col = position[2] + width - half, width = half, height = height }
  end
  local cells = to_cells(side, M.size(kind_of(window), side))
  if dimension(side) == "width" then
    return { row = 1, col = side == "right" and vim.o.columns - cells or 0, width = cells, height = rows }
  end
  local height = math.min(cells, rows)
  return { row = side == "bottom" and 1 + rows - height or 1, col = 0, width = vim.o.columns, height = height }
end

local function show_preview(window, side)
  hide_preview()
  local area = drop_area(window, side)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[buffer].bufhidden = "wipe"
  local text = names[kind_of(window)] .. " goes here"
  local lines = vim.fn["repeat"]({ "" }, math.floor(area.height / 2))
  lines[#lines + 1] = (" "):rep(math.max(0, math.floor((area.width - #text) / 2))) .. text
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  preview = vim.api.nvim_open_win(buffer, false, {
    relative = "editor",
    row = area.row,
    col = area.col,
    width = area.width,
    height = area.height,
    style = "minimal",
    border = "none",
    focusable = false,
    noautocmd = true,
    zindex = 60,
  })
  vim.wo[preview][0].winhighlight = "NormalFloat:DarkmatterDrop"
  vim.wo[preview][0].winblend = 25
end

local function header_under_mouse()
  local mouse = vim.fn.getmousepos()
  if mouse.winid == 0 or vim.api.nvim_win_get_config(mouse.winid).relative ~= "" then
    return nil
  end
  local on_header = vim.wo[mouse.winid].winbar ~= ""
    and mouse.screenrow - 1 == vim.api.nvim_win_get_position(mouse.winid)[1]
  return on_header and kind_of(mouse.winid) and mouse.winid or nil
end

local function follow_mouse()
  local mouse = vim.fn.getmousepos()
  local side
  if M.is_deliberate(drag, { row = mouse.screenrow, column = mouse.screencol }, drag.header) then
    side = M.side_at((mouse.screencol - 1) / (vim.o.columns - 1), (mouse.screenrow - 1) / (vim.o.lines - 1))
  end
  if side == drag.side then
    return
  end
  drag.side = side
  drag.swallow = true
  local window = drag.moving
  vim.schedule(function()
    if drag and drag.side == side and side and side ~= side_of(window) then
      show_preview(window, side)
    else
      hide_preview()
    end
  end)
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
    hide_preview()
    if finished.moving and finished.side and vim.api.nvim_win_is_valid(finished.moving) then
      M.move(finished.moving, finished.side)
      vim.api.nvim_set_current_win(finished.moving)
    end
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
    else
      local header = header_under_mouse()
      if header then
        local mouse = vim.fn.getmousepos()
        local first = vim.api.nvim_win_get_position(header)[2] + 1
        drag = {
          moving = header,
          header = { first = first, last = first + vim.api.nvim_win_get_width(header) - 1 },
          row = mouse.screenrow,
          column = mouse.screencol,
          sizes = {},
          window = header,
          typing = kind_of(header) ~= "explorer",
        }
      end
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
    if drag and drag.moving then
      follow_mouse()
      return ""
    end
    if drag and drag.fixed then
      return ""
    end
  end,
  LeftRelease = finish,
  ["2-LeftRelease"] = finish,
}

local function colors()
  local accent = vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg
  local background = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
  vim.api.nvim_set_hl(0, "DarkmatterDivider", { fg = accent, bold = true })
  vim.api.nvim_set_hl(0, "DarkmatterDrop", { fg = background or 0, bg = accent, bold = true })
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
      local saved = saved_panels()
      local opened = false
      for _, window in ipairs(docked_windows()) do
        local kind = kind_of(window)
        if kind and not vim.w[window].darkmatter_sized then
          vim.w[window].darkmatter_sized = true
          opened = true
          local choice = saved[kind] or {}
          local side = side_of(window)
          if choice.side and choice.side ~= side and side == defaults[kind].side then
            place(window, choice.side)
          else
            vim.w[window].darkmatter_size = choice[dimension(side)] or size_of(window)
          end
        end
      end
      if opened then
        settle()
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
