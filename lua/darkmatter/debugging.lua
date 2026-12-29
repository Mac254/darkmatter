local M = {}

local side_panels = 1

function M.close()
  require("dapui").close({})
  require("darkmatter.panels").settle()
end

local function open()
  require("dapui").open({})
end

local function finish()
  require("dapui").close({ layout = side_panels })
  require("darkmatter.panels").settle()
end

function M.setup(opts)
  local listeners = require("dap").listeners
  require("dapui").setup(opts)
  listeners.after.event_initialized.darkmatter = open
  listeners.before.event_terminated.darkmatter = vim.schedule_wrap(finish)
  listeners.before.event_exited.darkmatter = vim.schedule_wrap(finish)
end

return M
