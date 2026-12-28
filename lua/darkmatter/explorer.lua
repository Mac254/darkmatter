local M = {}

local pressed
local last_opened

local presses, repeats, drags, releases = {}, {}, {}, {}
for count, prefix in ipairs({ "", "2-", "3-", "4-" }) do
  presses[vim.keycode("<" .. prefix .. "LeftMouse>")] = true
  repeats[vim.keycode("<" .. prefix .. "LeftMouse>")] = count > 1
  drags[vim.keycode("<" .. prefix .. "LeftDrag>")] = true
  releases[vim.keycode("<" .. prefix .. "LeftRelease>")] = true
end

local function entry_under_mouse()
  local mouse = vim.fn.getmousepos()
  if mouse.winid == 0 or mouse.line == 0 or not vim.api.nvim_win_is_valid(mouse.winid) then
    return nil
  end
  if vim.bo[vim.api.nvim_win_get_buf(mouse.winid)].filetype ~= "neo-tree" then
    return nil
  end
  if vim.fn.screenpos(mouse.winid, mouse.line, 1).row ~= mouse.screenrow then
    return nil
  end
  local state = require("neo-tree.sources.manager").get_state_for_window(mouse.winid)
  local node = state and state.tree and state.tree:get_node(mouse.line)
  return node and { window = mouse.winid, state = state, id = node:get_id(), row = mouse.screenrow }
end

function M.open(entry)
  if not vim.api.nvim_win_is_valid(entry.window) or not entry.state.tree then
    return
  end
  local node, line = entry.state.tree:get_node(entry.id)
  if not node or not line then
    return
  end
  vim.api.nvim_set_current_win(entry.window)
  vim.cmd.stopinsert()
  vim.api.nvim_win_set_cursor(entry.window, { line, 0 })
  require("darkmatter.changes").open_from_list(entry.state)
end

local function press(again)
  pressed = entry_under_mouse()
  if not pressed then
    return nil
  end
  pressed.ignored = again and last_opened == pressed.id
  return again and "" or nil
end

local function release()
  local entry = pressed
  pressed = nil
  if not entry then
    return nil
  end
  local mouse = vim.fn.getmousepos()
  local stayed = mouse.winid == entry.window and math.abs(mouse.screenrow - entry.row) <= 1
  if stayed and not entry.ignored then
    last_opened = entry.id
    vim.schedule(function()
      M.open(entry)
    end)
  end
  return ""
end

local function handle(key)
  if presses[key] then
    return press(repeats[key])
  elseif drags[key] then
    return pressed and "" or nil
  elseif releases[key] then
    return release()
  end
end

function M.setup()
  vim.on_key(function(key)
    local ok, result = pcall(handle, key)
    return ok and result or nil
  end, vim.api.nvim_create_namespace("darkmatter_explorer"))
end

return M
