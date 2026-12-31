local M = {}

local view
local request = 0

function M.age(seconds)
  local steps =
    { { 60, "now" }, { 3600, "m", 60 }, { 86400, "h", 3600 }, { 604800, "d", 86400 }, { 31536000, "w", 604800 } }
  for _, step in ipairs(steps) do
    if seconds < step[1] then
      return step[3] and math.floor(seconds / step[3]) .. step[2] or step[2]
    end
  end
  return math.floor(seconds / 31536000) .. "y"
end

local function saved(path)
  local stat = vim.uv.fs_stat(path)
  if not stat then
    return nil
  end
  local age = M.age(os.time() - stat.mtime.sec)
  local date = os.date("%d %b %Y %H:%M", stat.mtime.sec)
  return (age == "now" and "saved just now" or "saved " .. age .. " ago") .. ", " .. date
end

local function git(root, arguments, done)
  vim.system(
    vim.list_extend({ "git", "-c", "core.quotepath=false" }, arguments),
    { cwd = root, timeout = 20000 },
    vim.schedule_wrap(function(result)
      done(result.code == 0, result.stdout or "")
    end)
  )
end

local commit_format = "--format=%an%x09%ar%x09%ad%x09%s"
local date_format = "--date=format:%d %b %Y %H:%M"

local function commit_text(output)
  local author, ago, date, subject = output:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\n]*)")
  return author and ("%s by %s, %s · %s"):format(ago, author, date, subject)
end

local function original_name(root, relative, done)
  git(root, { "diff", "HEAD", "-M", "--diff-filter=R", "--name-status" }, function(_, output)
    for old, new in output:gmatch("R%d+\t([^\t\n]+)\t([^\t\n]+)") do
      if new == relative then
        return done(old)
      end
    end
    done(relative)
  end)
end

local function committed(path, done, missing)
  local root = vim.fs.root(path, ".git")
  local relative = root and vim.fs.relpath(root, path)
  if not relative then
    if missing then
      missing()
    end
    return vim.notify("This file is not in a Git repository.", vim.log.levels.WARN)
  end
  original_name(root, relative, function(name)
    git(root, { "show", "HEAD:" .. name }, function(exists, text)
      git(root, { "log", "-1", commit_format, date_format, "--", name }, function(_, output)
        done({ root = root, name = name, exists = exists, text = exists and text or "", commit = commit_text(output) })
      end)
    end)
  end)
end

local function split_lines(text)
  local lines = vim.split(text, "\n")
  if #lines > 1 and lines[#lines] == "" then
    lines[#lines] = nil
  end
  return lines
end

function M.hunks(before, after)
  local function text(lines)
    return #lines == 0 and "" or table.concat(lines, "\n") .. "\n"
  end
  return vim.tbl_map(function(hunk)
    return { old = hunk[1], old_count = hunk[2], new = hunk[3], new_count = hunk[4] }
  end, vim.diff(text(before), text(after), { result_type = "indices", algorithm = "histogram" }) or {})
end

function M.hunk_at(hunks, line)
  return vim.iter(hunks):find(function(hunk)
    local first = math.max(1, hunk.new)
    return line >= first and line < first + math.max(1, hunk.new_count)
  end)
end

local function counted(hunks)
  local added, removed = 0, 0
  for _, hunk in ipairs(hunks) do
    added = added + hunk.new_count
    removed = removed + hunk.old_count
  end
  return ("+%d −%d"):format(added, removed)
end

local function usage_lines(buffer, enabled)
  if vim.lsp.codelens.enable and vim.api.nvim_buf_is_valid(buffer) then
    vim.lsp.codelens.enable(enabled, { bufnr = buffer })
  end
end

local function valid(window)
  return window and vim.api.nvim_win_is_valid(window)
end

function M.close()
  if not view then
    return false
  end
  local closing = view
  view = nil
  pcall(vim.api.nvim_del_augroup_by_name, "darkmatter_changes_view")
  if closing.had_usage_lines then
    usage_lines(closing.buffer, true)
  end
  if valid(closing.after) then
    vim.api.nvim_win_call(closing.after, function()
      vim.cmd.diffoff()
    end)
    vim.wo[closing.after][0].winbar = ""
    if closing.deleted then
      local previous = closing.previous
      if not vim.api.nvim_buf_is_valid(previous) then
        previous = vim.api.nvim_create_buf(true, false)
      end
      vim.api.nvim_win_set_buf(closing.after, previous)
    end
  end
  if valid(closing.before) then
    vim.api.nvim_win_close(closing.before, true)
  end
  require("darkmatter.tabs").refresh()
  return true
end

function M.is_here()
  return view ~= nil
    and valid(view.after)
    and vim.api.nvim_win_get_tabpage(view.after) == vim.api.nvim_get_current_tabpage()
end

function M.history()
  if vim.fn.exists(":DiffviewFileHistory") ~= 2 then
    return vim.notify("Install the Diff viewer extension first: :Darkmatter extensions", vim.log.levels.WARN)
  end
  local path = view and view.path or vim.api.nvim_buf_get_name(0)
  vim.cmd("DiffviewFileHistory " .. vim.fn.fnameescape(path))
end

local buttons = {
  {
    title = "Commit This File",
    label = " ✓ Commit ",
    about = "Saves the changes in this file to Git with a message.",
    action = "commit",
  },
  { title = "History", label = " History ", about = "Shows every commit that changed this file.", action = "history" },
  { title = "Close Comparison", label = " × ", about = "Goes back to the file.", action = "close" },
}

function M.fit(title, room)
  if vim.api.nvim_strwidth(title) <= room then
    return title
  end
  return room > 1 and vim.fn.strcharpart(title, 0, room - 1) .. "…" or ""
end

function M.render(side)
  local window = vim.api.nvim_get_current_win()
  if not view then
    return ""
  end
  local title = side == "before" and view.before_title or view.after_title
  local taken = side == "after"
      and vim.iter(buttons):fold(0, function(sum, button)
        return sum + vim.api.nvim_strwidth(button.label)
      end)
    or 0
  title = M.fit(title, vim.api.nvim_win_get_width(window) - taken - 2)
  local parts = { "%#DarkmatterTabActive# ", (title:gsub("%%", "%%%%")), " %#DarkmatterTab#%=" }
  local regions = {}
  if side == "after" then
    local at = vim.api.nvim_win_get_width(window) + 1
    for index = #buttons, 1, -1 do
      local button = buttons[index]
      local width = vim.api.nvim_strwidth(button.label)
      at = at - width
      regions[#regions + 1] = { first = at, last = at + width - 1, title = button.title, about = button.about }
    end
    for index, button in ipairs(buttons) do
      parts[#parts + 1] = ("%%%d@v:lua.DarkmatterChangesClick@%s%%X"):format(index, button.label)
    end
  end
  require("darkmatter.tabs").regions[window] = regions
  return table.concat(parts)
end

local function editor_window()
  local function usable(window)
    local buffer = vim.api.nvim_win_get_buf(window)
    local free = vim.bo[buffer].buftype == "" or vim.bo[buffer].filetype == "snacks_dashboard"
    return vim.api.nvim_win_get_config(window).relative == "" and free
  end
  local previous = vim.fn.win_getid(vim.fn.winnr("#"))
  if previous ~= 0 and usable(previous) then
    return previous
  end
  local found = vim.iter(vim.api.nvim_tabpage_list_wins(0)):find(usable)
  if found then
    return found
  end
  vim.cmd("botright vsplit")
  vim.cmd.enew()
  return vim.api.nvim_get_current_win()
end

M.editor_window = editor_window

local function scratch(lines, filetype)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  vim.bo[buffer].bufhidden = "wipe"
  vim.bo[buffer].modifiable = false
  if filetype then
    vim.bo[buffer].filetype = filetype
    pcall(vim.treesitter.start, buffer)
  end
  return buffer
end

local function winbar(side)
  return ("%%{%%v:lua.require'darkmatter.changes'.render('%s')%%}"):format(side)
end

local function show(path, old)
  local deleted = vim.uv.fs_stat(path) == nil
  M.close()
  local after = editor_window()
  vim.api.nvim_set_current_win(after)
  local previous = vim.api.nvim_win_get_buf(after)
  if deleted then
    vim.api.nvim_win_set_buf(after, scratch({}, nil))
  else
    vim.cmd("edit " .. vim.fn.fnameescape(path))
  end
  local current = vim.api.nvim_get_current_buf()
  local filetype = deleted and vim.filetype.match({ filename = path }) or vim.bo[current].filetype
  local before_lines = old.exists and split_lines(old.text) or {}
  local hunks = M.hunks(before_lines, deleted and {} or vim.api.nvim_buf_get_lines(current, 0, -1, false))
  local before = vim.api.nvim_open_win(scratch(before_lines, filetype), false, { split = "left", win = after })

  view = {
    path = path,
    before = before,
    after = after,
    buffer = current,
    had_usage_lines = vim.lsp.codelens.is_enabled ~= nil and vim.lsp.codelens.is_enabled({ bufnr = current }),
    deleted = deleted,
    previous = previous,
    before_title = old.exists and "Before · " .. (old.commit or "last commit") or "Before · not in any commit yet",
    after_title = deleted and "Now · deleted" or ("Now · %s · %s"):format(counted(hunks), saved(path)),
  }
  usage_lines(current, false)
  for side, window in pairs({ before = before, after = after }) do
    vim.api.nvim_win_call(window, function()
      vim.cmd.diffthis()
    end)
    vim.wo[window][0].winbar = winbar(side)
  end
  if hunks[1] and not deleted then
    local last = vim.api.nvim_buf_line_count(current)
    vim.api.nvim_win_set_cursor(after, { math.min(last, math.max(1, hunks[1].new)), 0 })
    vim.cmd("normal! zz")
  end

  local group = vim.api.nvim_create_augroup("darkmatter_changes_view", { clear = true })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = vim.schedule_wrap(function()
      if view and not (valid(view.before) and valid(view.after)) then
        M.close()
      end
    end),
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = vim.schedule_wrap(function()
      if view and valid(view.after) and vim.api.nvim_win_get_buf(view.after) ~= current then
        M.close()
      end
    end),
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    buffer = current,
    callback = function()
      if view then
        local now = M.hunks(before_lines, vim.api.nvim_buf_get_lines(current, 0, -1, false))
        view.after_title = ("Now · %s · %s"):format(counted(now), saved(path))
      end
    end,
  })
end

function M.open(path)
  path = path or vim.api.nvim_buf_get_name(0)
  if path == "" then
    return vim.notify("Save this file first.")
  end
  request = request + 1
  local mine = request
  local job = require("darkmatter.busy").start("Reading the file's history")
  committed(path, function(old)
    job.done()
    if mine ~= request then
      return
    end
    if old.text:find("\0", 1, true) then
      return vim.notify("This is not a text file, so its changes cannot be shown.")
    end
    show(path, old)
  end, job.done)
end

local function popup(lines, title)
  local buffer, window = vim.lsp.util.open_floating_preview(lines, "", {
    border = "rounded",
    max_width = math.floor(vim.o.columns * 0.7),
    max_height = math.floor(vim.o.lines * 0.5),
    wrap = false,
    focus_id = "darkmatter_change",
    title = " " .. title .. " ",
    close_events = { "CursorMoved", "CursorMovedI", "InsertEnter", "BufHidden" },
  })
  vim.keymap.set("n", "<Esc>", "<Cmd>close<CR>", { buffer = buffer, nowait = true })
  local space = vim.api.nvim_create_namespace("darkmatter_change")
  for index, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)) do
    local group = ({ ["−"] = "DiffDelete", ["+"] = "DiffAdd" })[vim.fn.strcharpart(line, 0, 1)]
    vim.api.nvim_buf_set_extmark(buffer, space, index - 1, 0, { line_hl_group = group or "Comment" })
  end
  return window
end

function M.peek(missing)
  local buffer = vim.api.nvim_get_current_buf()
  local path = vim.api.nvim_buf_get_name(buffer)
  local line = vim.api.nvim_win_get_cursor(0)[1]
  missing = missing or function()
    vim.notify("This line has not changed since the last commit.")
  end
  if vim.bo[buffer].buftype ~= "" or path == "" or not vim.fs.root(path, ".git") then
    return missing()
  end
  committed(path, function(old)
    if vim.api.nvim_get_current_buf() ~= buffer or old.text:find("\0", 1, true) then
      return
    end
    local before = old.exists and split_lines(old.text) or {}
    local after = vim.api.nvim_buf_get_lines(buffer, 0, -1, false)
    local hunk = M.hunk_at(M.hunks(before, after), line)
    if not hunk then
      return missing()
    end
    local lines = {}
    for index = hunk.old, hunk.old + hunk.old_count - 1 do
      lines[#lines + 1] = "− " .. before[index]
    end
    for index = hunk.new, hunk.new + hunk.new_count - 1 do
      lines[#lines + 1] = "+ " .. after[index]
    end
    lines[#lines + 1] = ""
    local now = vim.bo[buffer].modified and "not saved yet" or saved(path) or "not saved yet"
    local kind = hunk.old_count == 0 and "Added" or hunk.new_count == 0 and "Deleted" or "Changed"
    local title = kind .. ", not committed"
    lines[#lines + 1] = "Now: file " .. now
    if hunk.old_count == 0 then
      return popup(lines, title)
    end
    local range = ("%d,+%d"):format(hunk.old, hunk.old_count)
    git(old.root, { "blame", "-L", range, "--porcelain", "HEAD", "--", old.name }, function(_, blame)
      local newest, newest_time
      for hash, details in ("\n" .. blame):gmatch("\n(%x+) %d+ %d+ %d+\n(author .-)\nfilename") do
        local time = tonumber(details:match("author%-time (%d+)")) or 0
        if not newest_time or time > newest_time then
          newest, newest_time = hash, time
        end
      end
      if not newest then
        return popup(lines, title)
      end
      git(old.root, { "log", "-1", commit_format, date_format, newest }, function(_, output)
        lines[#lines + 1] = "Before: " .. (commit_text(output) or "")
        if vim.api.nvim_get_current_buf() == buffer then
          popup(lines, title)
        end
      end)
    end)
  end)
end

function M.open_from_list(state)
  local node = state.tree:get_node()
  if state.name == "git_status" and node and node.type == "file" then
    return M.open(node.path)
  end
  state.commands.open(state)
end

function M.list_age(_, node)
  local stat = node.type == "file" and vim.uv.fs_stat(node.path)
  return stat and { text = " " .. M.age(os.time() - stat.mtime.sec), highlight = "Comment" } or {}
end

function M.commit()
  if view then
    require("darkmatter.commit").start(view.path)
  end
end

function M.setup()
  _G.DarkmatterChangesClick = function(index)
    vim.schedule(function()
      M[buttons[index].action]()
    end)
  end
  local column = require("snacks.statuscolumn")
  local fold = column.click_fold
  column.click_fold = function()
    local mouse = vim.fn.getmousepos()
    if vim.fn.foldclosed(mouse.line) ~= -1 or not vim.api.nvim_win_is_valid(mouse.winid) then
      return fold()
    end
    vim.schedule(function()
      vim.api.nvim_set_current_win(mouse.winid)
      vim.api.nvim_win_set_cursor(mouse.winid, { mouse.line, 0 })
      vim.defer_fn(function()
        M.peek(function()
          if vim.fn.foldlevel(mouse.line) > 0 then
            vim.cmd("normal! za")
          end
        end)
      end, 40)
    end)
  end
end

return M
