local M = {}

local sideways = {
  ["<S-ScrollWheelDown>"] = "<ScrollWheelRight>",
  ["<S-ScrollWheelUp>"] = "<ScrollWheelLeft>",
}

local tab_steps = {
  ["<ScrollWheelDown>"] = 1,
  ["<ScrollWheelRight>"] = 1,
  ["<S-ScrollWheelDown>"] = 1,
  ["<ScrollWheelUp>"] = -1,
  ["<ScrollWheelLeft>"] = -1,
  ["<S-ScrollWheelUp>"] = -1,
}

local function is_file(window)
  return window ~= 0 and vim.bo[vim.api.nvim_win_get_buf(window)].buftype == "" and not vim.wo[window].diff
end

function M.key(key)
  local mouse = vim.fn.getmousepos()
  local tabs = require("darkmatter.tabs")
  if tabs.under_mouse(mouse) then
    vim.schedule(function()
      tabs.step(mouse.winid, tab_steps[key])
    end)
    return ""
  end
  local over_terminal = mouse.winid ~= 0 and vim.bo[vim.api.nvim_win_get_buf(mouse.winid)].buftype == "terminal"
  return not over_terminal and sideways[key] or key
end

function M.toggle_fold()
  local fold = not vim.wo.wrap
  vim.go.wrap = fold
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    if is_file(window) then
      vim.wo[window].wrap = fold
    end
  end
  vim.notify(fold and "Long lines fold to fit" or "Long lines stay on one line")
end

function M.setup()
  for key in pairs(tab_steps) do
    vim.keymap.set({ "n", "i", "x", "t" }, key, function()
      return M.key(key)
    end, { expr = true, desc = "Scroll" })
  end
  vim.keymap.set({ "n", "i", "x" }, "<A-z>", M.toggle_fold, { desc = "Fold long lines" })
end

return M
