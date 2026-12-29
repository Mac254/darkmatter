local M = {}

local delay = 450
local move_key = vim.keycode("<MouseMove>")

local panel_buttons = {
  { "Hide", "Hides the panel. What runs in it keeps running." },
  { "Fill the Window", "Makes the panel as large as the window. Click again to go back." },
  { "Close", "Ends the panel. Asks first if something is still running." },
}

local shown
local shown_id
local waiting_id
local timer

local function inside(regions, column)
  for _, region in ipairs(regions or {}) do
    if column >= region.first and column <= region.last then
      return region
    end
  end
end

local function panel_tip(window, kind, column)
  local width = vim.api.nvim_win_get_width(window)
  local slot = math.floor((width - column) / 3)
  local commit = kind == "explorer"
    and vim.b[vim.api.nvim_win_get_buf(window)].neo_tree_source == "git_status"
    and inside(require("darkmatter.commit").regions[window], column)
  if commit then
    return commit
  end
  if kind == "explorer" and slot == 0 then
    return { title = "Hide Explorer", shortcut = "Ctrl+B" }
  end
  local button = kind ~= "explorer" and panel_buttons[3 - slot]
  if button then
    return { title = button[1], about = button[2] }
  end
  local move = "Drag this header to another side of the window."
  local account = kind == "claude" and require("darkmatter.account").about()
  if account then
    return { title = "Claude Account", about = account .. "\n" .. move }
  end
  return { title = "Move Panel", about = move }
end

local function problem_tip(mouse)
  if mouse.line == 0 or mouse.column == 0 then
    return nil
  end
  local problems =
    require("darkmatter.problems").at(vim.api.nvim_win_get_buf(mouse.winid), mouse.line - 1, mouse.column - 1)
  if #problems == 0 then
    return nil
  end
  local messages = vim.tbl_map(function(problem)
    return problem.message .. (problem.source and "  (" .. problem.source .. ")" or "")
  end, problems)
  return { title = "Problem", about = table.concat(messages, "\n"), shortcut = "Quick fix: Ctrl+." }
end

function M.under_mouse()
  local mouse = vim.fn.getmousepos()
  if mouse.screenrow == 1 then
    return inside(require("darkmatter.toolbar").regions, mouse.screencol)
  end
  if mouse.winid == 0 or not vim.api.nvim_win_is_valid(mouse.winid) then
    return nil
  end
  local panels = require("darkmatter.panels")
  local floating = vim.api.nvim_win_get_config(mouse.winid).relative ~= ""
  local top = vim.api.nvim_win_get_position(mouse.winid)[1]
  if vim.wo[mouse.winid].winbar ~= "" and mouse.screenrow - 1 == top then
    local kind = panels.kind_of(mouse.winid) or (vim.w[mouse.winid].darkmatter_zoom and "terminal")
    if kind then
      return panel_tip(mouse.winid, kind, mouse.wincol)
    end
    if require("darkmatter.panel_buttons").tool_title(mouse.winid) then
      local on_close = mouse.wincol > vim.api.nvim_win_get_width(mouse.winid) - 3
      return on_close and { title = "Close Panel" } or nil
    end
    return inside(require("darkmatter.tabs").regions[mouse.winid], mouse.wincol)
  end
  if floating then
    return nil
  end
  if panels.divider_under_mouse() then
    return { title = "Resize", about = "Drag to resize. Double-click for the normal size." }
  end
  return problem_tip(mouse)
end

function M.lines(tip)
  local lines = {}
  lines[1] = tip.title .. (tip.shortcut and "   " .. tip.shortcut or "")
  for _, paragraph in ipairs(vim.split(tip.about or "", "\n", { trimempty = true })) do
    local line = ""
    for word in paragraph:gmatch("%S+") do
      if line ~= "" and vim.api.nvim_strwidth(line .. " " .. word) > 60 then
        lines[#lines + 1] = line
        line = word
      else
        line = line == "" and word or line .. " " .. word
      end
    end
    lines[#lines + 1] = line
  end
  return lines
end

function M.hide()
  if shown and vim.api.nvim_win_is_valid(shown) then
    vim.api.nvim_win_close(shown, true)
  end
  shown = nil
  shown_id = nil
end

local function show(tip, id)
  M.hide()
  local mouse = vim.fn.getmousepos()
  local lines = M.lines(tip)
  local width = 1
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line))
  end
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[buffer].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  vim.api.nvim_buf_set_extmark(buffer, vim.api.nvim_create_namespace("darkmatter_tips"), 0, 0, {
    end_col = #tip.title,
    hl_group = "Title",
  })
  local below = mouse.screenrow + #lines + 3 < vim.o.lines
  shown = vim.api.nvim_open_win(buffer, false, {
    relative = "editor",
    row = below and mouse.screenrow or mouse.screenrow - #lines - 3,
    col = math.max(0, math.min(mouse.screencol - 1, vim.o.columns - width - 4)),
    width = width,
    height = #lines,
    style = "minimal",
    border = "rounded",
    focusable = false,
    noautocmd = true,
    zindex = 250,
  })
  shown_id = id
end

local function identify(tip)
  return tip and table.concat({ tip.title, tip.shortcut or "", tip.about or "" }, "\0")
end

local function moved()
  local tip = M.under_mouse()
  local id = identify(tip)
  if id == shown_id and shown then
    return
  end
  if shown then
    vim.schedule(M.hide)
  end
  if id == waiting_id then
    return
  end
  waiting_id = id
  timer:stop()
  if not tip then
    return
  end
  timer:start(
    delay,
    0,
    vim.schedule_wrap(function()
      waiting_id = nil
      local current = M.under_mouse()
      if identify(current) == id then
        show(current, id)
      end
    end)
  )
end

function M.setup()
  timer = assert(vim.uv.new_timer())
  vim.on_key(function(key, typed)
    if key == move_key or typed == move_key then
      pcall(moved)
    elseif shown or waiting_id then
      timer:stop()
      waiting_id = nil
      vim.schedule(M.hide)
    end
  end, vim.api.nvim_create_namespace("darkmatter_tips_keys"))
end

return M
