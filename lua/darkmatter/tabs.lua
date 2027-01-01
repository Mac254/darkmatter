local missing = require("darkmatter.missing")

local M = {}

local expression = "%{%v:lua.require'darkmatter.tabs'.render()%}"

M.regions = {}

local views = {}
local saved = {}

local function show_saved(event)
  local length = require("darkmatter.motion").level().pulse * 2
  if length == 0 then
    return
  end
  saved[event.buf] = true
  vim.defer_fn(function()
    saved[event.buf] = nil
    vim.cmd.redrawstatus({ bang = true })
  end, length)
end

local function is_editor(window)
  if vim.wo[window].diff then
    return false
  end
  return vim.api.nvim_win_get_config(window).relative == "" and vim.bo[vim.api.nvim_win_get_buf(window)].buftype == ""
end

function M.buffers(current)
  return vim.tbl_filter(function(buffer)
    if not vim.bo[buffer].buflisted or vim.bo[buffer].buftype ~= "" then
      return false
    end
    return buffer == current or vim.bo[buffer].modified or vim.api.nvim_buf_get_name(buffer) ~= ""
  end, vim.api.nvim_list_bufs())
end

function M.labels(buffers)
  local count = {}
  local names = {}
  for _, buffer in ipairs(buffers) do
    local path = vim.api.nvim_buf_get_name(buffer)
    local name = path == "" and "Untitled" or vim.fn.fnamemodify(path, ":t")
    names[buffer] = name
    count[name] = (count[name] or 0) + 1
  end
  for _, buffer in ipairs(buffers) do
    local path = vim.api.nvim_buf_get_name(buffer)
    if path ~= "" and count[names[buffer]] > 1 then
      names[buffer] = vim.fn.fnamemodify(path, ":h:t") .. "/" .. names[buffer]
    end
  end
  return names
end

local function icon_for(name, active)
  local ok, icons = pcall(require, "mini.icons")
  if not ok then
    return "", nil
  end
  local icon, source = icons.get("file", name)
  local group = "DarkmatterTabIcon" .. source .. (active and "Active" or "")
  if vim.fn.hlexists(group) == 0 or vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = group })) then
    vim.api.nvim_set_hl(0, group, {
      fg = vim.api.nvim_get_hl(0, { name = source, link = false }).fg,
      bg = vim.api.nvim_get_hl(0, { name = active and "DarkmatterTabActive" or "DarkmatterTab", link = false }).bg,
    })
  end
  return icon .. " ", group
end

local function visible_range(widths, current, available)
  local first, last = current, current
  local used = widths[current] or 0
  while true do
    local grew = false
    if widths[last + 1] and used + widths[last + 1] <= available then
      last = last + 1
      used = used + widths[last]
      grew = true
    end
    if widths[first - 1] and used + widths[first - 1] <= available then
      first = first - 1
      used = used + widths[first]
      grew = true
    end
    if not grew then
      return first, last
    end
  end
end

function M.range_from(widths, first, available)
  local used = 0
  local furthest = #widths + 1
  while furthest > 1 and used + widths[furthest - 1] <= available do
    furthest = furthest - 1
    used = used + widths[furthest]
  end
  first = math.max(1, math.min(first, furthest, #widths))
  local last = first
  used = widths[first]
  while widths[last + 1] and used + widths[last + 1] <= available do
    last = last + 1
    used = used + widths[last]
  end
  return first, last
end

function M.under_mouse(mouse)
  if mouse.winid == 0 or not vim.api.nvim_win_is_valid(mouse.winid) then
    return false
  end
  return vim.wo[mouse.winid].winbar == expression
    and mouse.screenrow - 1 == vim.api.nvim_win_get_position(mouse.winid)[1]
end

function M.step(window, amount)
  local view = views[window]
  if not view or not vim.api.nvim_win_is_valid(window) then
    return
  end
  if amount > 0 and view.last == view.count or amount < 0 and view.first == 1 then
    return
  end
  view.wanted = view.first + amount
  vim.cmd.redrawstatus({ bang = true })
end

function M.render()
  local current = vim.api.nvim_get_current_buf()
  local buffers = M.buffers(current)
  local labels = M.labels(buffers)
  local widths = {}
  local position = 1
  for index, buffer in ipairs(buffers) do
    widths[index] = vim.api.nvim_strwidth(labels[buffer]) + 7
    if buffer == current then
      position = index
    end
  end

  local available = vim.api.nvim_win_get_width(0) - 4
  local window = vim.api.nvim_get_current_win()
  local view = views[window]
  local wanted = view and view.current == current and view.wanted
  local first, last
  if wanted then
    first, last = M.range_from(widths, wanted, available)
  else
    first, last = visible_range(widths, position, available)
  end
  views[window] = { current = current, wanted = wanted, first = first, last = last, count = #buffers }
  local regions = {}
  local at = first > 1 and 3 or 1
  local parts = { first > 1 and "%#DarkmatterTab#‹ " or "" }
  for index = first, last do
    local buffer = buffers[index]
    local active = buffer == current
    local base = active and "DarkmatterTabActive" or "DarkmatterTab"
    local icon, icon_group = icon_for(labels[buffer], active)
    if missing.is_missing(buffer) then
      base = active and "DarkmatterTabMissingActive" or "DarkmatterTabMissing"
    elseif #vim.diagnostic.get(buffer, { severity = vim.diagnostic.severity.ERROR }) > 0 then
      base = active and "DarkmatterTabErrorActive" or "DarkmatterTabError"
    end
    parts[#parts + 1] = ("%%#%s#%%%d@v:lua.DarkmatterTabClick@ %%#%s#%s%%#%s#%s %%X"):format(
      base,
      buffer,
      icon_group or base,
      icon,
      base,
      (labels[buffer]:gsub("%%", "%%%%"))
    )
    local width = vim.api.nvim_strwidth(icon .. labels[buffer]) + 2
    local path = vim.api.nvim_buf_get_name(buffer)
    regions[#regions + 1] = {
      first = at,
      last = at + width - 1,
      title = labels[buffer],
      about = missing.is_missing(buffer) and "No longer on disk. It may belong to another branch."
        or path ~= "" and vim.fn.fnamemodify(path, ":~:.")
        or "Not saved yet",
    }
    regions[#regions + 1] = {
      first = at + width,
      last = at + width + 1,
      title = "Close File",
      about = vim.bo[buffer].modified and "This file has changes that are not saved." or nil,
    }
    at = at + width + 2
    parts[#parts + 1] = ("%%%d@v:lua.DarkmatterTabClose@%s %%X"):format(
      buffer,
      vim.bo[buffer].modified and "●" or saved[buffer] and "✓" or "×"
    )
  end
  parts[#parts + 1] = last < #buffers and "%#DarkmatterTab# ›" or "%#DarkmatterTab#"
  M.regions[window] = regions
  return table.concat(parts)
end

function M.close(buffer, window)
  local copies = vim.tbl_filter(function(other)
    return is_editor(other) and vim.api.nvim_win_get_buf(other) == buffer
  end, vim.api.nvim_tabpage_list_wins(0))
  if #copies > 1 and vim.tbl_contains(copies, window) then
    return vim.api.nvim_win_close(window, false)
  end
  if vim.api.nvim_buf_is_valid(buffer) then
    Snacks.bufdelete(buffer)
  end
end

M.groups = { "others", "right", "saved", "all" }

function M.closable(which, keep)
  local buffers = M.buffers(keep)
  if which == "all" then
    return buffers
  end
  if which == "saved" then
    return vim.tbl_filter(function(buffer)
      return not vim.bo[buffer].modified
    end, buffers)
  end
  if which == "others" then
    return vim.tbl_filter(function(buffer)
      return buffer ~= keep
    end, buffers)
  end
  if which == "right" then
    local index = vim.fn.index(buffers, keep)
    return index < 0 and {} or vim.list_slice(buffers, index + 2)
  end
  return {}
end

local function show_remaining(closing)
  local current = vim.api.nvim_get_current_buf()
  local remaining = vim.tbl_filter(function(buffer)
    return not vim.tbl_contains(closing, buffer)
  end, M.buffers(current))
  local shown = vim.tbl_contains(remaining, current) and current or remaining[1]
  if not shown then
    return
  end
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_editor(window) and vim.tbl_contains(closing, vim.api.nvim_win_get_buf(window)) then
      vim.api.nvim_win_set_buf(window, shown)
    end
  end
end

local function drop(buffers)
  show_remaining(buffers)
  for _, buffer in ipairs(buffers) do
    if vim.api.nvim_buf_is_valid(buffer) then
      Snacks.bufdelete({ buf = buffer, force = true })
    end
  end
end

local function save_all(buffers)
  local saved, kept = {}, {}
  for _, buffer in ipairs(buffers) do
    local ok = vim.api.nvim_buf_get_name(buffer) ~= ""
      and pcall(vim.api.nvim_buf_call, buffer, function()
        vim.cmd("silent write")
      end)
    table.insert(ok and saved or kept, buffer)
  end
  return saved, kept
end

function M.close_group(which, keep)
  keep = keep and vim.api.nvim_buf_is_valid(keep) and keep or vim.api.nvim_get_current_buf()
  local chosen = M.closable(which, keep)
  local edited = vim.tbl_filter(function(buffer)
    return vim.bo[buffer].modified
  end, chosen)
  drop(vim.tbl_filter(function(buffer)
    return not vim.bo[buffer].modified
  end, chosen))
  if #edited == 0 then
    return
  end
  local prompt = #edited == 1 and "1 file has unsaved changes" or #edited .. " files have unsaved changes"
  vim.ui.select({ "Save and close", "Close without saving", "Keep them open" }, { prompt = prompt }, function(choice)
    if choice == "Close without saving" then
      return drop(edited)
    end
    if choice ~= "Save and close" then
      return
    end
    local saved, kept = save_all(edited)
    drop(saved)
    if #kept > 0 then
      vim.notify(
        #kept == 1 and "1 file has no name yet, so it stayed open."
          or #kept .. " files could not be saved, so they stayed open.",
        vim.log.levels.WARN
      )
    end
  end)
end

local function close(buffer)
  local window = vim.fn.getmousepos().winid
  vim.schedule(function()
    M.close(buffer, window)
  end)
end

local function attach(window)
  if vim.g.darkmatter_app == 1 then
    return
  end
  local current = vim.wo[window].winbar
  local wanted = is_editor(window) and expression or ""
  if current ~= wanted and (wanted ~= "" or current == expression) then
    vim.api.nvim_set_option_value("winbar", wanted, { scope = "local", win = window })
  end
end

function M.refresh()
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    attach(window)
  end
end

local function colors()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  for _, group in ipairs(vim.fn.getcompletion("DarkmatterTabIcon", "highlight")) do
    vim.api.nvim_set_hl(0, group, {})
  end
  local normal, bar, muted = get("Normal"), get("StatusLine"), get("Comment")
  if muted.fg and bar.bg then
    muted.fg = require("darkmatter.readable").lift(muted.fg, bar.bg)
  end
  local set = vim.api.nvim_set_hl
  set(0, "DarkmatterToolbar", { fg = normal.fg, bg = bar.bg })
  set(0, "DarkmatterToolbarTitle", { fg = muted.fg, bg = bar.bg })
  set(0, "DarkmatterToolbarRun", { fg = get("DiagnosticOk").fg, bg = bar.bg })
  set(0, "DarkmatterToolbarOpen", { fg = get("Function").fg, bg = normal.bg, bold = true })
  set(0, "DarkmatterTab", { fg = muted.fg, bg = bar.bg })
  set(0, "DarkmatterTabActive", { fg = normal.fg, bg = normal.bg, bold = true })
  set(0, "DarkmatterTabMissing", { fg = muted.fg, bg = bar.bg, strikethrough = true })
  set(0, "DarkmatterTabMissingActive", { fg = muted.fg, bg = normal.bg, strikethrough = true })
  set(0, "DarkmatterTabError", { fg = get("DiagnosticError").fg, bg = bar.bg })
  set(0, "DarkmatterTabErrorActive", { fg = get("DiagnosticError").fg, bg = normal.bg, bold = true })
end

function M.setup()
  _G.DarkmatterTabClick = function(buffer, _, button)
    if button == "m" then
      return close(buffer)
    end
    local window = vim.fn.getmousepos().winid
    vim.schedule(function()
      if vim.api.nvim_win_is_valid(window) and vim.api.nvim_buf_is_valid(buffer) then
        vim.api.nvim_set_current_win(window)
        vim.api.nvim_win_set_buf(window, buffer)
      end
    end)
  end
  _G.DarkmatterTabClose = close

  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_tabs", { clear = true })
  vim.api.nvim_create_autocmd("BufWritePost", { group = group, callback = show_saved })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "TermOpen" }, {
    group = group,
    callback = function()
      attach(vim.api.nvim_get_current_win())
    end,
  })
  vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "BufModifiedSet", "DiagnosticChanged" }, {
    group = group,
    callback = vim.schedule_wrap(function()
      vim.cmd("redrawstatus!")
    end),
  })
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    attach(window)
  end
end

return M
