local M = {}

local double_clicked = false

local function clicked_on_entry()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= vim.api.nvim_get_current_win() or mouse.line ~= vim.fn.line(".") then
    return false
  end
  return vim.fn.screenpos(mouse.winid, mouse.line, 1).row == mouse.screenrow
end

function M.release(state)
  local was_double = double_clicked
  double_clicked = false
  if not was_double and clicked_on_entry() then
    require("darkmatter.changes").open_from_list(state)
  end
end

function M.double_click()
  double_clicked = true
end

return M
