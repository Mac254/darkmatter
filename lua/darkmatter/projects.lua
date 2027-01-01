local state = require("darkmatter.state")

local M = {}

local limit = 30

local function normalize(path)
  return vim.fs.normalize(vim.fn.fnamemodify(path, ":p")):gsub("(.)/$", "%1")
end

local function age(timestamp)
  local seconds = math.max(os.time() - timestamp, 0)
  if seconds < 60 then
    return "just now"
  end
  for _, unit in ipairs({ { 86400, "day" }, { 3600, "hour" }, { 60, "minute" } }) do
    local count = math.floor(seconds / unit[1])
    if count > 0 then
      return ("%d %s%s ago"):format(count, unit[2], count == 1 and "" or "s")
    end
  end
end

local function stored()
  return state.read(state.projects_file).items or {}
end

function M.list()
  return vim.tbl_filter(function(project)
    return vim.fn.isdirectory(project.path) == 1
  end, stored())
end

function M.forget(path)
  local items = vim.tbl_filter(function(project)
    return project.path ~= path
  end, stored())
  state.write(state.projects_file, { items = items })
end

function M.remember(path)
  path = normalize(path)
  if path == vim.fs.normalize("~") or path == "/" then
    return
  end
  local items = vim.tbl_filter(function(project)
    return project.path ~= path
  end, stored())
  table.insert(items, 1, { path = path, opened = os.time() })
  state.write(state.projects_file, { items = vim.list_slice(items, 1, limit) })
end

local function show_start()
  if vim.g.darkmatter_app == 1 then
    return
  end
  if vim.bo.filetype ~= "snacks_dashboard" then
    Snacks.dashboard.open({ buf = vim.api.nvim_get_current_buf(), win = vim.api.nvim_get_current_win() })
  end
end

local function has_session()
  local persistence = require("persistence")
  return vim.fn.filereadable(persistence.current()) == 1
    or vim.fn.filereadable(persistence.current({ branch = false })) == 1
end

local function restore()
  if vim.g.darkmatter_app == 1 then
    return require("darkmatter.app_session").restore()
  end
  if has_session() then
    require("persistence").load()
  else
    show_start()
  end
  if vim.g.darkmatter_app ~= 1 then
    vim.cmd("Neotree show dir=" .. vim.fn.fnameescape(vim.fn.getcwd()))
  end
end

local function close_everything()
  vim.cmd("silent! Neotree close")
  vim.cmd("silent! tabonly")
  vim.cmd("silent! only")
  local empty = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_win_set_buf(0, empty)
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if buffer ~= empty and vim.api.nvim_buf_is_valid(buffer) then
      local terminal = vim.bo[buffer].buftype == "terminal"
      if terminal or vim.bo[buffer].buflisted then
        pcall(vim.api.nvim_buf_delete, buffer, { force = terminal })
      end
    end
  end
end

local function has_files()
  return vim.iter(vim.api.nvim_list_bufs()):any(function(buffer)
    return vim.bo[buffer].buflisted and vim.bo[buffer].buftype == "" and vim.api.nvim_buf_get_name(buffer) ~= ""
  end)
end

local function switch(path)
  if vim.g.darkmatter_app == 1 then
    local session = require("darkmatter.app_session")
    session.save()
    session.pause()
  elseif has_files() then
    vim.cmd("silent! Neotree close")
    require("persistence").save()
  end
  close_everything()
  vim.cmd.cd(vim.fn.fnameescape(path))
  M.remember(path)
  restore()
end

function M.resume(path, files)
  close_everything()
  vim.cmd.cd(vim.fn.fnameescape(path))
  if files then
    return restore()
  end
  show_start()
  if vim.g.darkmatter_app ~= 1 then
    vim.cmd("Neotree show dir=" .. vim.fn.fnameescape(path))
  end
end

function M.open(path, done)
  path = normalize(path)
  if vim.fn.isdirectory(path) == 0 then
    return vim.notify("That folder no longer exists: " .. path, vim.log.levels.WARN)
  end
  local unsaved = vim.tbl_filter(function(buffer)
    return vim.bo[buffer].modified and vim.bo[buffer].buftype == ""
  end, vim.api.nvim_list_bufs())
  local function go()
    switch(path)
    if done then
      done()
    end
  end
  if #unsaved == 0 then
    return go()
  end
  vim.ui.select({ "Save all and switch", "Cancel" }, {
    prompt = #unsaved == 1 and "1 file has unsaved changes" or #unsaved .. " files have unsaved changes",
  }, function(choice)
    if choice ~= "Save all and switch" then
      return
    end
    local ok, message = pcall(vim.cmd, "wall")
    if not ok then
      return vim.notify("Save these files first:\n" .. message, vim.log.levels.ERROR)
    end
    go()
  end)
end

function M.last()
  local project = M.list()[1]
  if project then
    return M.open(project.path)
  end
  vim.notify("No projects yet. Use File › Open Folder to add one.")
end

function M.pick()
  local items = {
    { text = "Open Folder", browse = true },
  }
  for _, project in ipairs(M.list()) do
    items[#items + 1] = { text = project.path, project = project }
  end
  Snacks.picker.pick({
    source = "darkmatter_projects",
    title = "Projects: Enter to open, Ctrl+X to remove from the list",
    items = items,
    layout = { preset = "vscode", layout = { width = 0.6, min_width = 90 } },
    sort = { fields = { "score:desc", "idx" } },
    format = function(item)
      if item.browse then
        return { { "\u{f07c}  Open Folder…", "Special" } }
      end
      local path = item.project.path
      return {
        { "\u{f07b}  ", "Directory" },
        { Snacks.picker.util.align(vim.fs.basename(path), 26), "Title" },
        { Snacks.picker.util.align(age(item.project.opened), 16), "Special" },
        { vim.fn.fnamemodify(vim.fs.dirname(path), ":~"), "Comment" },
      }
    end,
    actions = {
      forget_project = function(picker, item)
        if item and item.project then
          M.forget(item.project.path)
          picker:close()
          vim.schedule(M.pick)
        end
      end,
    },
    win = { input = { keys = { ["<c-x>"] = { "forget_project", mode = { "n", "i" } } } } },
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          if item.browse then
            M.browse()
          else
            M.open(item.project.path)
          end
        end)
      end
    end,
  })
end

function M.browse()
  local home = vim.fs.normalize("~")
  local fd = vim.fn.executable("fd") == 1 and "fd" or vim.fn.executable("fdfind") == 1 and "fdfind"
  local command = fd and { fd, "--type", "d", "--max-depth", "4", "--exclude", "node_modules", ".", home }
    or { "find", home, "-maxdepth", "4", "-type", "d", "-not", "-path", "*/.*", "-not", "-path", "*/node_modules*" }
  local job = require("darkmatter.busy").start("Listing your folders")
  vim.system(command, { text = true }, function(result)
    vim.schedule(function()
      job.done()
      local items = {}
      for line in vim.gsplit(result.stdout or "", "\n", { trimempty = true }) do
        local path = line:gsub("(.)/$", "%1")
        items[#items + 1] = { text = path:sub(#home + 2), path = path }
      end
      Snacks.picker.pick({
        source = "darkmatter_folders",
        title = "Open Folder: search, or type a full path",
        items = items,
        layout = { preset = "vscode" },
        format = function(item)
          return { { "\u{f07b}  ", "Directory" }, { "~/" .. item.text } }
        end,
        confirm = function(picker, item)
          local typed = vim.fn.expand(picker.input:get())
          picker:close()
          local path = typed:find("^/") and vim.fn.isdirectory(typed) == 1 and typed or item and item.path
          if path then
            vim.schedule(function()
              M.open(path)
            end)
          end
        end,
      })
    end)
  end)
end

function M.dashboard_items()
  local items = {}
  for index, project in ipairs(vim.list_slice(M.list(), 1, 5)) do
    items[#items + 1] = {
      icon = "\u{f07b} ",
      key = tostring(index),
      desc = vim.fs.basename(project.path) .. "  " .. age(project.opened),
      action = function()
        M.open(project.path)
      end,
    }
  end
  if #items > 0 then
    table.insert(items, 1, { title = "Recent Projects", padding = 1 })
  end
  return items
end

function M.open_argument()
  if vim.fn.argc() ~= 1 or vim.fn.isdirectory(vim.fn.argv(0)) == 0 then
    return
  end
  vim.cmd.cd(vim.fn.fnameescape(vim.fn.argv(0)))
  vim.cmd("silent! %argdelete")
  M.remember(vim.fn.getcwd())

  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      local buffer = vim.api.nvim_get_current_buf()
      if vim.fn.isdirectory(vim.api.nvim_buf_get_name(buffer)) == 1 then
        vim.cmd.enew()
        vim.api.nvim_buf_delete(buffer, { force = true })
      end
      vim.schedule(restore)
    end,
  })
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_projects", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "PersistenceSavePre",
    callback = function()
      vim.cmd("silent! Neotree close")
    end,
  })
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    once = true,
    callback = vim.schedule_wrap(function()
      local current = vim.fn.getcwd()
      if vim.uv.fs_stat(current .. "/.git") then
        M.remember(current)
      end
    end),
  })
end

return M
