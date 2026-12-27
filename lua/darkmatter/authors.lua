local state = require("darkmatter.state")

local M = {}

function M.enabled()
  return state.get("line_authors") ~= false
end

function M.toggle()
  local enabled = not M.enabled()
  state.set("line_authors", enabled)
  require("gitsigns").toggle_current_line_blame(enabled)
  vim.notify(enabled and "Line authors are shown." or "Line authors are hidden.")
end

function M.line()
  require("gitsigns").blame_line({ full = true })
end

function M.file()
  require("gitsigns").blame()
end

return M
