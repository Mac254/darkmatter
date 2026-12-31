local M = {}

local function run(arguments, done, folder)
  vim.system(
    vim.list_extend({ "git" }, arguments),
    {
      cwd = folder or vim.fn.getcwd(),
      text = true,
      timeout = 120000,
      detach = true,
      env = { GIT_TERMINAL_PROMPT = "0" },
    },
    vim.schedule_wrap(function(result)
      local output = result.code == 0 and result.stdout or (result.stdout or "") .. "\n" .. (result.stderr or "")
      done(result.code == 0, (output:gsub("%s+$", "")))
    end)
  )
end

M.run = run

function M.refresh()
  vim.cmd("silent! checktime")
  if package.loaded["neo-tree.events"] then
    local events = require("neo-tree.events")
    events.fire_event(events.GIT_EVENT)
  end
  require("darkmatter.commit").update()
end

local function act(doing, arguments, success, problem)
  local job = require("darkmatter.busy").start(doing)
  run(arguments, function(ok, output)
    if ok then
      job.done(success)
    else
      job.done(problem .. "\n" .. output, vim.log.levels.ERROR)
    end
    M.refresh()
  end)
end

M.act = act

function M.commit()
  require("darkmatter.commit").start()
end

function M.commit_file()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or path == "" then
    return vim.notify("Open the file you want to commit first.")
  end
  require("darkmatter.commit").start(path)
end

function M.push()
  require("darkmatter.commit").push()
end

function M.pull()
  act("Pulling", { "pull", "--ff-only" }, "Up to date.", "The pull did not work.")
end

function M.new_branch()
  vim.ui.input({ prompt = "New branch name" }, function(name)
    if name and vim.trim(name) ~= "" then
      name = vim.trim(name):gsub("%s+", "-")
      act(
        "Creating the branch",
        { "switch", "--create", name },
        "Now on " .. name .. ".",
        "The branch was not created."
      )
    end
  end)
end

function M.shelve()
  vim.cmd("silent! wall")
  act(
    "Putting changes aside",
    { "stash", "push", "--include-untracked" },
    "Changes put aside.",
    "The changes were not put aside."
  )
end

function M.unshelve()
  act("Bringing changes back", { "stash", "pop" }, "Changes brought back.", "The changes were not brought back.")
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
