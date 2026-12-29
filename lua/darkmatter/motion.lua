local state = require("darkmatter.state")

local M = {}

M.levels = {
  { id = "full", label = "Full", cursor = 0.05, trail = 0.3, scroll = 0.2, pulse = 420, fade = true },
  { id = "subtle", label = "Subtle", cursor = 0.03, trail = 0, scroll = 0.1, pulse = 220 },
  { id = "off", label = "Off", cursor = 0, trail = 0, scroll = 0, pulse = 0 },
}

local space = vim.api.nvim_create_namespace("darkmatter_motion")

function M.level()
  local chosen = state.get("motion")
  return vim.iter(M.levels):find(function(level)
    return level.id == chosen
  end) or M.levels[1]
end

function M.apply()
  local level = M.level()
  vim.g.neovide_cursor_animation_length = level.cursor
  vim.g.neovide_cursor_trail_size = level.trail
  vim.g.neovide_scroll_animation_length = level.scroll
  vim.g.snacks_animate = level.id ~= "off"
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

function M.choose()
  vim.ui.select(M.levels, {
    prompt = "Motion",
    format_item = function(level)
      return level.label .. (level == M.level() and "  (now)" or "")
    end,
  }, function(level)
    if not level then
      return
    end
    state.set("motion", level.id)
    M.apply()
    M.pulse()
    vim.api.nvim_exec_autocmds("User", { pattern = "DarkmatterMotion" })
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
  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_motion", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd("CursorMoved", { group = group, callback = far_jump })
end

return M
