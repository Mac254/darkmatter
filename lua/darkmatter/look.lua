local state = require("darkmatter.state")

local M = { names = { "solid", "glass" } }

function M.current()
  local saved = state.get("look")
  return vim.tbl_contains(M.names, saved) and saved or "solid"
end

function M.set(name)
  if not vim.tbl_contains(M.names, name) then
    return false
  end
  state.set("look", name)
  require("darkmatter.app_ui").look()
  return true
end

function M.toggle()
  if vim.g.darkmatter_window == nil then
    return vim.notify("The glass look is part of the Darkmatter window: darkmatter --desktop")
  end
  M.set(M.current() == "glass" and "solid" or "glass")
end

return M
