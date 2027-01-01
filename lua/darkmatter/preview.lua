local M = {}

local group = vim.api.nvim_create_augroup("darkmatter_preview", { clear = true })
local delay = 120
local shown
local timer

function M.window_channel()
  if vim.g.darkmatter_window == nil then
    return nil
  end
  for _, ui in ipairs(vim.api.nvim_list_uis()) do
    if ui.chan and ui.chan > 0 then
      return ui.chan
    end
  end
end

function M.available()
  return M.window_channel() ~= nil
end

local function hex(color)
  return color and ("#%06x"):format(color) or nil
end

function M.theme()
  local readable = require("darkmatter.readable")
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local normal = get("Normal")
  local page = normal.bg or (vim.o.background == "light" and 0xffffff or 0x1a1b26)
  local dark = readable.contrast(page, 0xffffff) > readable.contrast(page, 0x000000)
  local ink = readable.lift(normal.fg or (dark and 0xefefef or 0x191919), page, 7)
  local function role(name, fallback)
    return hex(readable.lift(get(name).fg or fallback, page, 4.6))
  end
  return {
    dark = dark,
    page = hex(page),
    ink = hex(ink),
    quiet = role("Comment", ink),
    accent = role("Function", ink),
    string = role("String", ink),
    keyword = role("Keyword", ink),
    number = role("Number", ink),
    panel = hex(readable.mix(page, ink, 0.06)),
    line = hex(readable.mix(page, ink, 0.16)),
    motion = require("darkmatter.motion").level().id,
  }
end

function M.message(buffer)
  local window = vim.fn.bufwinid(buffer)
  local line = window ~= -1 and vim.api.nvim_win_get_cursor(window)[1] or 1
  return {
    kind = "markdown",
    buffer = buffer,
    path = vim.api.nvim_buf_get_name(buffer),
    text = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n"),
    line = line,
    theme = M.theme(),
  }
end

local function send(payload)
  local channel = M.window_channel()
  if channel then
    vim.rpcnotify(channel, "darkmatter_preview", payload)
  end
end

local function push()
  if shown and vim.api.nvim_buf_is_valid(shown) then
    send(M.message(shown))
  end
end

local function schedule_push()
  if timer then
    timer:stop()
  else
    timer = vim.uv.new_timer()
  end
  timer:start(delay, 0, vim.schedule_wrap(push))
end

local document = false

function M.close()
  if not shown and not document then
    return
  end
  shown = nil
  document = false
  vim.api.nvim_clear_autocmds({ group = group })
  send({ kind = "close" })
end

function M.open(buffer)
  buffer = buffer or vim.api.nvim_get_current_buf()
  if not M.available() then
    return false
  end
  M.close()
  require("darkmatter.app_preview").close()
  shown = buffer
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    buffer = buffer,
    callback = schedule_push,
  })
  vim.api.nvim_create_autocmd("CursorMoved", {
    group = group,
    buffer = buffer,
    callback = function()
      send({ kind = "scroll", buffer = buffer, line = vim.api.nvim_win_get_cursor(0)[1] })
    end,
  })
  vim.api.nvim_create_autocmd({ "BufWipeout", "BufDelete" }, { group = group, buffer = buffer, callback = M.close })
  vim.api.nvim_create_autocmd({ "ColorScheme", "User" }, {
    group = group,
    pattern = { "*", "DarkmatterMotion" },
    callback = push,
  })
  push()
  return true
end

function M.toggle(buffer)
  buffer = buffer or vim.api.nvim_get_current_buf()
  if shown == buffer then
    M.close()
    return true
  end
  return M.open(buffer)
end

function M.is_open()
  return shown ~= nil or document
end

function M.is_document()
  return document
end

function M.document(path, library)
  local file = io.open(path, "r")
  if not file or not M.available() then
    return false
  end
  local text = file:read("*a")
  file:close()
  if not document then
    M.close()
  end
  require("darkmatter.app_preview").close()
  document = true
  send({ kind = "markdown", buffer = 0, path = path, text = text, line = 1, theme = M.theme(), library = library })
  return true
end

return M
