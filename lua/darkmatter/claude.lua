local M = {}

local editor

local function install()
  vim.ui.select({ "Install", "Not now" }, { prompt = "Claude Code is not installed yet" }, function(choice)
    if choice == "Install" then
      require("darkmatter.extensions").set(require("darkmatter.catalog").find("claude-code"), true)
      require("darkmatter.maintenance").sync()
    end
  end)
end

local function start(command)
  vim.cmd(command)
  vim.schedule(function()
    if vim.bo.buftype ~= "terminal" and editor and vim.api.nvim_win_is_valid(editor) then
      vim.api.nvim_set_current_win(editor)
    end
  end)
end

function M.run(command)
  local item = require("darkmatter.catalog").find("claude-code")
  if not require("darkmatter.extensions").installed()[item.module] then
    return install()
  end
  if vim.fn.executable("claude") == 0 then
    return vim.notify("Install the Claude Code app first: https://claude.com/claude-code", vim.log.levels.WARN)
  end
  if vim.fn.exists(":" .. command:match("^%w+")) == 0 then
    return vim.notify("Restart Darkmatter to finish installing Claude Code.")
  end
  if vim.bo.buftype == "" then
    editor = vim.api.nvim_get_current_win()
  end
  if not command:match("^ClaudeCode%f[%s%z]") then
    return start(command)
  end
  require("darkmatter.instructions").before_claude(function()
    start(command)
  end)
end

function M.command(command)
  return function()
    M.run(command)
  end
end

return M
