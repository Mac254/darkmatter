local state = require("darkmatter.state")

local M = {}

local config = vim.fn.stdpath("config")

local function finish(job, result, message)
  if result.code ~= 0 then
    local detail = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
    return job.done("That did not finish:\n" .. detail:sub(-1500), vim.log.levels.ERROR)
  end
  if vim.fn.exists(":restart") ~= 2 then
    return job.done(message .. " Close and reopen Darkmatter to use it.")
  end
  job.done()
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

function M.step(output)
  local last
  for step in output:gmatch("(Installing [^\r\n]- ready)") do
    last = step
  end
  return last
end

function M.sync(opts)
  opts = opts or {}
  local job = opts.job or require("darkmatter.busy").start("Applying extensions")
  local output = {}
  local function listen(_, text)
    if text then
      output[#output + 1] = text
      local step = M.step(text)
      if step then
        job.say(step)
      end
    end
  end
  vim.system(M.sync_command(opts.restore), { text = true, stdout = listen }, function(result)
    result.stdout = table.concat(output)
    vim.schedule(function()
      finish(job, result, opts.message or "Extensions are ready.")
    end)
  end)
end

function M.update()
  local job = require("darkmatter.busy").start("Checking for updates")
  vim.system({ "git", "-C", config, "pull", "--ff-only" }, { text = true }, function(pull)
    vim.schedule(function()
      if pull.code ~= 0 then
        return finish(job, pull)
      end
      state.merge_lock()
      job.say("Updating plugins")
      M.sync({
        restore = true,
        job = job,
        message = "Darkmatter " .. require("darkmatter.release").read() .. " is installed.",
      })
    end)
  end)
end

return M
