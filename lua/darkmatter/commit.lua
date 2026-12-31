local M = {}

local check_every = 5000

M.status = nil
M.regions = {}

local raw
local reading = false
local rest_until = 0
local draft

local function git()
  return require("darkmatter.git")
end

local function count_of(number, word)
  return number .. " " .. word .. (number == 1 and "" or "s")
end

M.count_of = count_of

function M.parse(output)
  local status = { ahead = 0, behind = 0, staged = 0, conflicts = 0, files = {} }
  local fields = vim.split(output, "\0", { trimempty = true })
  local index = 1
  local function add(path, state, from)
    local file = { path = path, from = from, staged = state:match("^[^.?]") ~= nil, untracked = state == "?" }
    status.files[#status.files + 1] = file
    status.staged = status.staged + (file.staged and 1 or 0)
  end
  while fields[index] do
    local field = fields[index]
    local kind = field:sub(1, 1)
    if kind == "#" then
      status.upstream = field:match("^# branch%.upstream (.+)$") or status.upstream
      local ahead, behind = field:match("^# branch%.ab %+(%d+) %-(%d+)$")
      if ahead then
        status.ahead, status.behind = tonumber(ahead), tonumber(behind)
      end
    elseif kind == "1" then
      add(field:match("^1 %S+" .. (" %S+"):rep(6) .. " (.+)$"), field:sub(3, 4))
    elseif kind == "2" then
      index = index + 1
      add(field:match("^2 %S+" .. (" %S+"):rep(7) .. " (.+)$"), field:sub(3, 4), fields[index])
    elseif kind == "u" then
      status.conflicts = status.conflicts + 1
      add(field:match("^u %S+" .. (" %S+"):rep(8) .. " (.+)$"), "..")
    elseif kind == "?" then
      add(field:sub(3), "?")
    end
    index = index + 1
  end
  return status
end

function M.read(done)
  local root = vim.fs.root(vim.fn.getcwd(), ".git")
  if not root then
    return done(nil, "")
  end
  local arguments = { "--no-optional-locks", "status", "--porcelain=v2", "--branch", "-z", "--untracked-files=all" }
  git().run(arguments, function(ok, output)
    if not ok then
      return done(nil, "")
    end
    local status = M.parse(output)
    status.root = root
    if status.upstream then
      return done(status, output)
    end
    git().run({ "rev-list", "--count", "HEAD", "--not", "--remotes" }, function(counted, number)
      status.ahead = counted and tonumber(number) or 0
      done(status, output .. number)
    end, root)
  end, root)
end

function M.update()
  if reading then
    return
  end
  reading = true
  local started = vim.uv.now()
  M.read(function(status, output)
    reading = false
    rest_until = vim.uv.now() + 20 * (vim.uv.now() - started)
    if output == raw then
      return
    end
    raw = output
    M.status = status
    if package.loaded["neo-tree.events"] then
      local events = require("neo-tree.events")
      events.fire_event(events.GIT_EVENT)
    end
    vim.cmd("redrawstatus! | redrawtabline")
  end)
end

function M.badge()
  local count = M.status and #M.status.files or 0
  return count > 99 and "99+" or count > 0 and tostring(count) or nil
end

function M.sync_text()
  local parts = {}
  if M.status and M.status.ahead > 0 then
    parts[#parts + 1] = "↑" .. M.status.ahead
  end
  if M.status and M.status.behind > 0 then
    parts[#parts + 1] = "↓" .. M.status.behind
  end
  return table.concat(parts, " ")
end

function M.buttons(status)
  if not status then
    return {}
  end
  local buttons = {
    {
      label = " ✓ ",
      title = "Commit",
      about = ("Saves your changes to Git with a message. %s changed."):format(count_of(#status.files, "file")),
      shortcut = "Space g c",
      action = "start",
    },
    {
      label = " ↑" .. status.ahead .. " ",
      title = "Push",
      about = ("Sends your commits to the server. %s waiting."):format(count_of(status.ahead, "commit")),
      shortcut = "Space g p",
      action = "push",
    },
  }
  if status.behind > 0 then
    buttons[#buttons + 1] = {
      label = " ↓" .. status.behind .. " ",
      title = "Pull",
      about = ("Gets the newest commits. %s waiting."):format(count_of(status.behind, "commit")),
      shortcut = "Space g P",
      action = "pull",
    }
  end
  return buttons
end

function M.header(window, taken)
  local buttons = M.buttons(M.status)
  local width = vim.iter(buttons):fold(0, function(sum, button)
    return sum + vim.api.nvim_strwidth(button.label)
  end)
  local at = vim.api.nvim_win_get_width(window) - taken - width + 1
  local regions, parts = {}, {}
  for index, button in ipairs(buttons) do
    local size = vim.api.nvim_strwidth(button.label)
    regions[index] = vim.tbl_extend("force", button, { first = at, last = at + size - 1 })
    parts[index] = ("%%%d@v:lua.DarkmatterCommitClick@%s%%X"):format(index, button.label)
    at = at + size
  end
  M.regions[window] = regions
  return table.concat(parts)
end

local function finish()
  git().refresh()
end

function M.push()
  M.read(function(status)
    if not status then
      return vim.notify("This folder is not a Git repository.", vim.log.levels.WARN)
    end
    if status.upstream and status.ahead == 0 then
      return vim.notify("Nothing to push. Every commit is already on the server.")
    end
    local arguments = status.upstream and { "push" } or { "push", "--set-upstream", "origin", "HEAD" }
    local commits = count_of(status.ahead, "commit")
    git().act("Pushing " .. commits, arguments, "Pushed " .. commits .. ".", "The push did not work.")
  end)
end

local function save(choice, status, message)
  local job = require("darkmatter.busy").start("Committing " .. count_of(choice.count, "file"))
  local function stop(problem, output)
    job.done(problem .. "\n" .. output, vim.log.levels.ERROR)
  end
  local paths = {}
  for _, file in ipairs(choice.files or {}) do
    paths[#paths + 1] = file.path
    paths[#paths + 1] = file.from
  end
  local function commit()
    local arguments = { "--literal-pathspecs", "commit", "-m", message }
    if choice.files then
      vim.list_extend(arguments, { "--" })
      vim.list_extend(arguments, paths)
    end
    git().run(arguments, function(ok, output)
      if not ok then
        draft = message
        stop("The commit did not work. Your message is kept.", output)
        return finish()
      end
      draft = nil
      job.done(("Committed %s: %s"):format(count_of(choice.count, "file"), message))
      if choice.files and #choice.files == 1 then
        require("darkmatter.changes").close()
      end
      finish()
      if choice.push then
        M.push()
      end
    end, status.root)
  end
  if choice.staged then
    return commit()
  end
  local add = { "add", "--all" }
  if choice.files then
    add = { "--literal-pathspecs", "add", "--all", "--" }
    for _, file in ipairs(choice.files) do
      if not (file.staged and not vim.uv.fs_lstat(status.root .. "/" .. file.path)) then
        add[#add + 1] = file.path
      end
    end
    if add[#add] == "--" then
      return commit()
    end
  end
  git().run(add, function(ok, output)
    if ok then
      commit()
    else
      draft = message
      stop("The files could not be prepared. Your message is kept.", output)
      finish()
    end
  end, status.root)
end

function M.choices(status, path)
  local choices = {}
  local function offer(label, choice)
    choices[#choices + 1] = vim.tbl_extend("error", { label = label }, choice)
    choices[#choices + 1] = vim.tbl_extend("error", { label = label .. " and push", push = true }, choice)
  end
  if path then
    local files = vim.tbl_filter(function(file)
      return file.path == path or vim.startswith(file.path, path .. "/")
    end, status.files)
    if #files > 0 then
      local single = #files == 1 and files[1].path == path
      offer(single and "Commit this file" or "Commit this folder (" .. #files .. ")", { files = files, count = #files })
    end
    return choices
  end
  if status.staged > 0 then
    offer("Commit only what is staged (" .. status.staged .. ")", { staged = true, count = status.staged })
  end
  if #status.files > 0 then
    offer("Commit every change (" .. #status.files .. ")", { count = #status.files })
    choices[#choices + 1] = { label = "Look at the changes first", look = true }
  end
  return choices
end

function M.start(path)
  vim.cmd("silent! wall")
  M.read(function(status)
    if not status then
      return vim.notify("This folder is not a Git repository.", vim.log.levels.WARN)
    end
    if status.conflicts > 0 then
      return vim.notify(
        ("Fix the conflicts in %s first."):format(count_of(status.conflicts, "file")),
        vim.log.levels.WARN
      )
    end
    local relative = path and vim.fs.relpath(status.root, path)
    if path and not relative then
      return vim.notify("This file is not in the open project.", vim.log.levels.WARN)
    end
    local choices = M.choices(status, relative)
    if #choices == 0 then
      return vim.notify(path and "This has no changes to commit." or "Nothing to commit.")
    end
    local files = vim.tbl_filter(function(file)
      return not relative or file.path == relative or vim.startswith(file.path, relative .. "/")
    end, status.files)
    require("darkmatter.practices").before_commit(status.root, files, function()
      vim.ui.select(choices, {
        prompt = relative and "Commit " .. vim.fs.basename(relative) or "Commit",
        format_item = function(choice)
          return choice.label
        end,
      }, function(choice)
        if not choice then
          return
        end
        if choice.look then
          return git().open_diff("")
        end
        vim.ui.input({ prompt = "Commit message", default = draft }, function(message)
          message = vim.trim(message or "")
          if message ~= "" then
            save(choice, status, message)
          end
        end)
      end)
    end)
  end)
end

function M.stage(path)
  git().act(
    "Adding to the next commit",
    { "--literal-pathspecs", "add", "--all", "--", path },
    "Added to the next commit.",
    "It was not added."
  )
end

function M.unstage(path)
  git().act(
    "Leaving out of the next commit",
    { "--literal-pathspecs", "reset", "--quiet", "--", path },
    "Left out of the next commit.",
    "It was not left out."
  )
end

function M.setup()
  _G.DarkmatterCommitClick = function(index)
    require("darkmatter.panels").swallow_release()
    local button = M.buttons(M.status)[index]
    if button then
      vim.schedule(button.action == "pull" and git().pull or M[button.action])
    end
  end
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("darkmatter_commit", { clear = true }),
    callback = vim.schedule_wrap(M.update),
  })
  vim.uv.new_timer():start(
    check_every,
    check_every,
    vim.schedule_wrap(function()
      if vim.uv.now() >= rest_until then
        M.update()
      end
    end)
  )
end

return M
