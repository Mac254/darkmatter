local state = require("darkmatter.state")

local M = {}

local config = vim.fn.stdpath("config")

local function finish(result, message)
  if result.code ~= 0 then
    local detail = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
    return vim.notify("That did not finish:\n" .. detail:sub(-1500), vim.log.levels.ERROR)
  end
  if vim.fn.exists(":restart") ~= 2 then
    return vim.notify(message .. " Close and reopen Darkmatter to use it.")
  end
  vim.ui.select({ "Reload now", "Later" }, { prompt = message }, function(choice)
    if choice == "Reload now" then
      vim.schedule(require("darkmatter.reload").start)
    end
  end)
end

function M.sync_command(restore)
  local command = { vim.v.progpath, "--headless" }
  if restore then
    command[#command + 1] = "+Lazy! restore"
  end
  return vim.list_extend(command, { "+Lazy! clean", "+luafile " .. config .. "/scripts/verify.lua" })
end

function M.sync(opts)
  opts = opts or {}
  vim.notify(opts.start_message or "Applying extensions…")
  vim.system(M.sync_command(opts.restore), { text = true }, function(result)
    vim.schedule(function()
      finish(result, opts.message or "Extensions are ready.")
    end)
  end)
end

function M.update()
  vim.notify("Checking for updates…")
  vim.system({ "git", "-C", config, "pull", "--ff-only" }, { text = true }, function(pull)
    vim.schedule(function()
      if pull.code ~= 0 then
        return finish(pull)
      end
      state.merge_lock()
      M.sync({
        restore = true,
        start_message = "Updating plugins…",
        message = "Darkmatter " .. require("darkmatter.release").read() .. " is installed.",
      })
    end)
  end)
end

return M
