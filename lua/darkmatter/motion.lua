local state = require("darkmatter.state")

local M = {}

M.controls = {
  {
    id = "cursor",
    label = "Cursor glide",
    window = true,
    choices = { { "Off", 0 }, { "Quick", 0.03 }, { "Normal", 0.05 }, { "Slow", 0.08 } },
  },
  {
    id = "trail",
    label = "Cursor trail",
    window = true,
    choices = { { "Off", 0 }, { "Short", 0.3 }, { "Long", 0.6 } },
  },
  {
    id = "scroll",
    label = "Smooth scrolling",
    choices = { { "Off", 0 }, { "Quick", 0.1 }, { "Normal", 0.2 }, { "Slow", 0.3 } },
  },
  { id = "indent", label = "Indent guide animation", choices = { { "Off", false }, { "On", true } } },
  {
    id = "pulse",
    label = "Highlight flashes",
    about = "after a jump, a click or a save",
    choices = { { "Off", 0 }, { "Short", 220 }, { "Normal", 420 } },
  },
  { id = "spinners", label = "Loading spinners", choices = { { "Off", false }, { "On", true } } },
  {
    id = "map",
    label = "Code Map movement",
    choices = { { "Off", "off" }, { "Subtle", "subtle" }, { "Full", "full" } },
  },
}

M.levels = {
  {
    id = "full",
    label = "Full",
    values = { cursor = 0.05, trail = 0.3, scroll = 0.2, indent = true, pulse = 420, spinners = true, map = "full" },
  },
  {
    id = "subtle",
    label = "Subtle",
    values = { cursor = 0.03, trail = 0, scroll = 0.1, indent = true, pulse = 220, spinners = true, map = "subtle" },
  },
  {
    id = "off",
    label = "Off",
    values = { cursor = 0, trail = 0, scroll = 0, indent = false, pulse = 0, spinners = false, map = "off" },
  },
}

local space = vim.api.nvim_create_namespace("darkmatter_motion")
M.system_reduced = false

local function find(list, id)
  return vim.iter(list):find(function(entry)
    return entry.id == id
  end)
end

local function allowed(control, value)
  return vim.iter(control.choices):any(function(choice)
    return choice[2] == value
  end)
end

function M.saved()
  local saved = state.get("motion")
  if type(saved) == "string" then
    saved = { preset = saved }
  end
  saved = type(saved) == "table" and saved or {}
  local preset = (saved.preset == "custom" or find(M.levels, saved.preset)) and saved.preset or "full"
  local custom = {}
  for _, control in ipairs(M.controls) do
    local value = type(saved.custom) == "table" and saved.custom[control.id]
    if value ~= nil and allowed(control, value) then
      custom[control.id] = value
    end
  end
  return { preset = preset, custom = custom, system = saved.system ~= false }
end

function M.values(saved)
  saved = saved or M.saved()
  if saved.preset == "custom" then
    return vim.tbl_extend("force", M.levels[1].values, saved.custom)
  end
  return vim.deepcopy(find(M.levels, saved.preset).values)
end

function M.reduced()
  return M.saved().system and M.system_reduced
end

function M.level()
  local saved = M.saved()
  local reduced = saved.system and M.system_reduced
  local level = reduced and M.levels[3].values or M.values(saved)
  level = vim.deepcopy(level)
  level.id = reduced and "off" or saved.preset
  level.fade = level.pulse >= 420
  return level
end

function M.apply()
  local level = M.level()
  vim.g.neovide_cursor_animation_length = level.cursor
  vim.g.neovide_cursor_trail_size = level.trail
  vim.g.neovide_scroll_animation_length = level.scroll
  vim.g.snacks_animate = level.cursor > 0 or level.scroll > 0 or level.indent or level.pulse > 0
  vim.g.snacks_animate_scroll = level.scroll > 0
  vim.g.snacks_animate_indent = level.indent
  vim.g.snacks_animate_dim = level.pulse > 0
end

local function changed()
  M.apply()
  M.pulse()
  vim.api.nvim_exec_autocmds("User", { pattern = "DarkmatterMotion" })
end

local function store(saved)
  state.set("motion", saved)
  changed()
end

function M.set_preset(id)
  local saved = M.saved()
  saved.preset = id
  saved.custom = {}
  store(saved)
end

function M.set(id, value)
  local control = find(M.controls, id)
  assert(control and allowed(control, value), "unknown motion setting " .. tostring(id))
  local saved = M.saved()
  saved.custom = M.values(saved)
  saved.custom[id] = value
  saved.preset = "custom"
  for _, level in ipairs(M.levels) do
    if vim.deep_equal(level.values, saved.custom) then
      saved.preset, saved.custom = level.id, {}
    end
  end
  store(saved)
end

function M.follow_system(follow)
  local saved = M.saved()
  saved.system = follow
  store(saved)
end

function M.read_system(callback)
  local function finish(reduced)
    vim.schedule(function()
      local before = M.system_reduced
      M.system_reduced = reduced
      if before ~= reduced then
        changed()
      end
      if callback then
        callback(reduced)
      end
    end)
  end
  local command
  if vim.uv.os_uname().sysname == "Darwin" then
    command = { "defaults", "read", "com.apple.universalaccess", "reduceMotion" }
  elseif vim.fn.executable("gsettings") == 1 then
    command = { "gsettings", "get", "org.gnome.desktop.interface", "enable-animations" }
  else
    return finish(false)
  end
  local ok = pcall(vim.system, command, { text = true }, function(result)
    local answer = vim.trim(result.stdout or "")
    finish(result.code == 0 and (answer == "1" or answer == "false"))
  end)
  if not ok then
    finish(false)
  end
end

function M.pulse(window)
  local level = M.level()
  window = window or vim.api.nvim_get_current_win()
  if level.pulse == 0 or not vim.api.nvim_win_is_valid(window) then
    return
  end
  local buffer = vim.api.nvim_win_get_buf(window)
  local row = vim.api.nvim_win_get_cursor(window)[1] - 1
  local mark = vim.api.nvim_buf_set_extmark(buffer, space, row, 0, {
    line_hl_group = "DarkmatterPulse",
    priority = 40,
  })
  local function clear()
    if vim.api.nvim_buf_is_valid(buffer) then
      vim.api.nvim_buf_del_extmark(buffer, space, mark)
    end
  end
  if not level.fade then
    return vim.defer_fn(clear, level.pulse)
  end
  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(buffer) then
      pcall(vim.api.nvim_buf_set_extmark, buffer, space, row, 0, {
        id = mark,
        line_hl_group = "DarkmatterPulseSoft",
        priority = 40,
      })
    end
    vim.defer_fn(clear, level.pulse / 2)
  end, level.pulse / 2)
end

local function label_of(control, value)
  local choice = vim.iter(control.choices):find(function(entry)
    return entry[2] == value
  end)
  return choice and choice[1] or "?"
end

function M.rows()
  local saved, level = M.saved(), M.level()
  local window = require("darkmatter.fonts").is_window()
  local preset = saved.preset == "custom" and "Custom" or find(M.levels, saved.preset).label
  local rows = { { kind = "preset", text = "Preset", value = preset } }
  for _, control in ipairs(M.controls) do
    local note = control.about or (control.window and not window and "in the window version" or nil)
    rows[#rows + 1] = {
      kind = "control",
      control = control,
      text = control.label,
      value = label_of(control, level[control.id]),
      note = note,
    }
  end
  rows[#rows + 1] = {
    kind = "system",
    text = "Follow the system's Reduce motion",
    value = saved.system and "On" or "Off",
    note = M.system_reduced and "your system asks for less motion" or nil,
  }
  if M.reduced() then
    for index = 2, #rows - 1 do
      rows[index].note = "off while your system asks for less motion"
    end
  end
  return rows
end

local function choose_value(row, reopen)
  if row.kind == "system" then
    M.follow_system(row.value ~= "On")
    return reopen()
  end
  local options = row.kind == "preset" and M.levels or row.control.choices
  vim.ui.select(options, {
    prompt = row.text,
    format_item = function(option)
      local label = option.label or option[1]
      return label .. (label == row.value and "  (now)" or "")
    end,
  }, function(option)
    if option then
      if row.kind == "preset" then
        M.set_preset(option.id)
      else
        M.set(row.control.id, option[2])
      end
    end
    reopen()
  end)
end

function M.choose()
  M.read_system(function()
    local rows = M.rows()
    local width = 0
    for _, row in ipairs(rows) do
      width = math.max(width, vim.fn.strdisplaywidth(row.text))
    end
    vim.ui.select(rows, {
      prompt = "Motion",
      format_item = function(row)
        local text = row.text .. (" "):rep(width - vim.fn.strdisplaywidth(row.text) + 3) .. row.value
        return row.note and (text .. "   · " .. row.note) or text
      end,
    }, function(row)
      if row then
        choose_value(row, M.choose)
      end
    end)
  end)
end

local function colors()
  local readable = require("darkmatter.readable")
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local page = get("Normal").bg or (vim.o.background == "light" and 0xffffff or 0x1a1b26)
  local accent = get("Function").fg or get("Normal").fg or 0x7aa2f7
  vim.api.nvim_set_hl(0, "DarkmatterPulse", { bg = readable.mix(page, accent, 0.28) })
  vim.api.nvim_set_hl(0, "DarkmatterPulseSoft", { bg = readable.mix(page, accent, 0.14) })
end

local function far_jump()
  local before = vim.w.darkmatter_place
  local buffer, line = vim.api.nvim_get_current_buf(), vim.fn.line(".")
  vim.w.darkmatter_place = { buffer, line }
  if vim.bo.buftype ~= "" or not before or vim.fn.mode() ~= "n" then
    return
  end
  local first, last = vim.w.darkmatter_top or 1, vim.w.darkmatter_bottom or math.huge
  vim.w.darkmatter_top, vim.w.darkmatter_bottom = vim.fn.line("w0"), vim.fn.line("w$")
  if before[1] ~= buffer or (line < first or line > last) and math.abs(line - before[2]) > 5 then
    M.pulse()
  end
end

function M.setup()
  M.apply()
  M.read_system()
  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_motion", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd("CursorMoved", { group = group, callback = far_jump })
end

return M
