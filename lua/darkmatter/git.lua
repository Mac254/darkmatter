local M = {}

M.ahead_behind = ""

local function run(arguments, done)
  vim.system(
    vim.list_extend({ "git" }, arguments),
    { cwd = vim.fn.getcwd(), text = true, timeout = 120000, detach = true, env = { GIT_TERMINAL_PROMPT = "0" } },
    vim.schedule_wrap(function(result)
      local output = result.code == 0 and result.stdout or (result.stdout or "") .. "\n" .. (result.stderr or "")
      done(result.code == 0, (output:gsub("%s+$", "")))
    end)
  )
end

local function failed(title, output)
  vim.notify(title .. "\n" .. output, vim.log.levels.ERROR)
end

function M.refresh()
  vim.cmd("silent! checktime")
  if package.loaded["neo-tree.events"] then
    local events = require("neo-tree.events")
    events.fire_event(events.GIT_EVENT)
  end
  run({ "rev-list", "--left-right", "--count", "HEAD...@{upstream}" }, function(ok, output)
    local ahead, behind = output:match("^(%d+)%s+(%d+)$")
    local parts = {}
    if ok and ahead and ahead ~= "0" then
      parts[#parts + 1] = "↑" .. ahead
    end
    if ok and behind and behind ~= "0" then
      parts[#parts + 1] = "↓" .. behind
    end
    M.ahead_behind = table.concat(parts, " ")
  end)
end

local function act(arguments, success, problem)
  run(arguments, function(ok, output)
    if ok then
      vim.notify(success)
    else
      failed(problem, output)
    end
    M.refresh()
  end)
end

local function write_commit(stage_all)
  vim.ui.input({ prompt = "Commit message" }, function(message)
    if not message or vim.trim(message) == "" then
      return
    end
    local function commit()
      act({ "commit", "-m", message }, "Committed: " .. message, "The commit did not work.")
    end
    if not stage_all then
      return commit()
    end
    run({ "add", "--all" }, function(ok, output)
      if ok then
        commit()
      else
        failed("The files could not be staged.", output)
      end
    end)
  end)
end

function M.commit()
  vim.cmd("silent! wall")
  run({ "status", "--porcelain" }, function(ok, output)
    if not ok then
      return failed("This folder is not a Git repository.", output)
    end
    if output == "" then
      return vim.notify("Nothing to commit.")
    end
    local rows = vim.split(output, "\n")
    local staged = #vim.tbl_filter(function(row)
      return row:match("^[MADRCT]") ~= nil
    end, rows)
    local everything = { "Commit every change (" .. #rows .. ")", true }
    local choices = staged > 0 and { { "Commit only what is staged (" .. staged .. ")", false }, everything }
      or { everything }
    choices[#choices + 1] = { "Look at the changes first" }
    vim.ui.select(choices, {
      prompt = "Commit",
      format_item = function(choice)
        return choice[1]
      end,
    }, function(choice)
      if not choice then
        return
      end
      if choice[2] == nil then
        return M.open_diff("")
      end
      write_commit(choice[2])
    end)
  end)
end

function M.push()
  run({ "rev-parse", "--abbrev-ref", "@{upstream}" }, function(has_upstream)
    local arguments = has_upstream and { "push" } or { "push", "--set-upstream", "origin", "HEAD" }
    vim.notify("Pushing…")
    act(arguments, "Pushed.", "The push did not work.")
  end)
end

function M.pull()
  vim.notify("Pulling…")
  act({ "pull", "--ff-only" }, "Up to date.", "The pull did not work.")
end

function M.new_branch()
  vim.ui.input({ prompt = "New branch name" }, function(name)
    if name and vim.trim(name) ~= "" then
      name = vim.trim(name):gsub("%s+", "-")
      act({ "switch", "--create", name }, "Now on " .. name .. ".", "The branch was not created.")
    end
  end)
end

function M.shelve()
  vim.cmd("silent! wall")
  act({ "stash", "push", "--include-untracked" }, "Changes put aside.", "The changes were not put aside.")
end

function M.unshelve()
  act({ "stash", "pop" }, "Changes brought back.", "The changes were not brought back.")
end

function M.open_diff(arguments)
  if vim.fn.exists(":DiffviewOpen") ~= 2 then
    return vim.notify("Install the Diff viewer extension first: :Darkmatter extensions", vim.log.levels.WARN)
  end
  vim.cmd("DiffviewOpen " .. arguments)
end

local function side_by_side(open)
  vim.cmd("tab split")
  vim.cmd.diffthis()
  open()
  vim.cmd.diffthis()
  vim.cmd.wincmd("p")
end

function M.compare_clipboard()
  local filetype = vim.bo.filetype
  side_by_side(function()
    vim.cmd("rightbelow vnew")
    vim.bo.buftype = "nofile"
    vim.bo.bufhidden = "wipe"
    vim.bo.filetype = filetype
    vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(vim.fn.getreg("+"), "\n"))
  end)
end

local function compare_file()
  Snacks.picker.files({
    title = "Compare with file",
    confirm = function(picker, item)
      picker:close()
      if item then
        side_by_side(function()
          vim.cmd("rightbelow vsplit " .. vim.fn.fnameescape(Snacks.picker.util.path(item)))
        end)
      end
    end,
  })
end

local function compare_ref(source, field, title)
  return function()
    Snacks.picker[source]({
      title = title,
      confirm = function(picker, item)
        picker:close()
        if item and item[field] then
          M.open_diff(item[field])
        end
      end,
    })
  end
end

local function compare_main()
  run({ "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }, function(ok, output)
    M.open_diff((ok and output or "origin/main") .. "...HEAD")
  end)
end

M.comparisons = {
  {
    "All uncommitted changes",
    function()
      M.open_diff("")
    end,
  },
  {
    "This file since the last commit",
    function()
      M.open_diff("-- " .. vim.fn.fnameescape(vim.fn.expand("%")))
    end,
  },
  {
    "Staged changes",
    function()
      M.open_diff("--staged")
    end,
  },
  { "This branch against the main branch", compare_main },
  { "Another branch", compare_ref("git_branches", "branch", "Compare with branch") },
  { "An earlier commit", compare_ref("git_log", "commit", "Compare with commit") },
  { "This file with another file", compare_file },
  { "This file with the clipboard", M.compare_clipboard },
}

function M.compare()
  vim.ui.select(M.comparisons, {
    prompt = "Compare",
    format_item = function(choice)
      return choice[1]
    end,
  }, function(choice)
    if choice then
      choice[2]()
    end
  end)
end

function M.close_compare()
  local changes = require("darkmatter.changes")
  if changes.is_here() then
    return changes.close()
  end
  if vim.fn.exists(":DiffviewClose") == 2 and package.loaded["diffview.lib"] then
    if require("diffview.lib").get_current_view() then
      return vim.cmd.DiffviewClose()
    end
  end
  if vim.wo.diff then
    vim.cmd.diffoff({ bang = true })
    if vim.fn.tabpagenr("$") > 1 then
      vim.cmd.tabclose()
    end
  end
end

function M.change(direction)
  return function()
    if vim.wo.diff then
      return vim.cmd.normal({ direction == "next" and "]c" or "[c", bang = true })
    end
    require("gitsigns").nav_hunk(direction)
  end
end

function M.change_action(name)
  return function()
    require("gitsigns")[name]()
  end
end

function M.setup()
  vim.opt.diffopt:append({ "algorithm:histogram", "indent-heuristic" })
  pcall(function()
    vim.opt.diffopt:append("linematch:60")
  end)
  pcall(function()
    vim.opt.diffopt:append("inline:word")
  end)
  vim.api.nvim_create_autocmd({ "FocusGained", "DirChanged", "TermLeave" }, {
    group = vim.api.nvim_create_augroup("darkmatter_git", { clear = true }),
    callback = M.refresh,
  })
  vim.defer_fn(M.refresh, 500)
end

return M
