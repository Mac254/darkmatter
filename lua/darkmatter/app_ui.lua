local M = {}

M.delay = 30

local timer
local cursor_timer
local last_state
local branches = {}
local reviews = {}

function M.enabled()
  return vim.g.darkmatter_app == 1
end

local function channel()
  return require("darkmatter.preview").window_channel()
end

local function send(kind, payload)
  local target = channel()
  if target then
    payload.kind = kind
    vim.rpcnotify(target, "darkmatter_ui", payload)
  end
end

local function branch(root)
  if branches[root] ~= nil then
    return branches[root] or nil
  end
  branches[root] = false
  vim.system({ "git", "-C", root, "branch", "--show-current" }, { text = true }, function(result)
    local name = result.code == 0 and vim.trim(result.stdout or "") or ""
    branches[root] = name ~= "" and name or false
    vim.schedule(M.queue)
  end)
end

local function counts(buffer)
  local severity = vim.diagnostic.severity
  local total = { errors = 0, warnings = 0 }
  for _, item in ipairs(vim.diagnostic.get(buffer)) do
    if item.severity == severity.ERROR then
      total.errors = total.errors + 1
    elseif item.severity == severity.WARN then
      total.warnings = total.warnings + 1
    end
  end
  return total
end

local mode_names = {
  n = "Ready",
  i = "Typing",
  v = "Selecting",
  V = "Selecting lines",
  ["\22"] = "Selecting a block",
  s = "Selecting",
  R = "Replacing",
  c = "Command",
  t = "Terminal",
}

function M.tabs()
  local tabs = require("darkmatter.tabs")
  local current = vim.api.nvim_get_current_buf()
  local buffers = tabs.buffers(current)
  local labels = tabs.labels(buffers)
  local list = {}
  for _, buffer in ipairs(buffers) do
    local path = vim.api.nvim_buf_get_name(buffer)
    list[#list + 1] = {
      id = buffer,
      label = labels[buffer],
      path = path,
      modified = vim.bo[buffer].modified,
      current = buffer == current,
      errors = counts(buffer).errors,
    }
  end
  return list
end

local function review_window()
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    local buffer = vim.api.nvim_win_get_buf(window)
    if vim.b[buffer].claudecode_diff_tab_name then
      return window, buffer
    end
  end
end

local function claude_window()
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buffer = vim.api.nvim_win_get_buf(window)
    if vim.bo[buffer].buftype == "terminal" and vim.api.nvim_buf_get_name(buffer):lower():find("claude", 1, true) then
      return window
    end
  end
end

function M.claude()
  local loaded = package.loaded.claudecode
  local connected = loaded ~= nil and pcall(loaded.is_claude_connected) and loaded.is_claude_connected() == true
  local review
  local window, buffer = review_window()
  if window then
    local name = vim.b[buffer].claudecode_diff_tab_name
    local path = reviews[name]
    review = { file = path and vim.fs.basename(path) or "a file" }
  end
  return { connected = connected, open = claude_window() ~= nil, review = review }
end

function M.welcome()
  local buffer = vim.api.nvim_get_current_buf()
  if vim.bo[buffer].filetype == "snacks_dashboard" then
    return true
  end
  if vim.api.nvim_buf_get_name(buffer) ~= "" or vim.bo[buffer].buftype ~= "" or vim.bo[buffer].modified then
    return false
  end
  return vim.api.nvim_buf_line_count(buffer) == 1
    and vim.api.nvim_buf_get_lines(buffer, 0, 1, false)[1] == ""
    and #M.tabs() <= 1
end

function M.state()
  local buffer = vim.api.nvim_get_current_buf()
  local root = vim.fn.getcwd()
  local clients = vim.tbl_map(function(client)
    return client.name
  end, vim.lsp.get_clients({ bufnr = buffer }))
  local workspace = counts(nil)
  local recent = {}
  for _, project in ipairs(vim.list_slice(require("darkmatter.projects").list(), 1, 8)) do
    recent[#recent + 1] = { name = vim.fs.basename(project.path), path = project.path }
  end
  return {
    root = root,
    project = vim.fs.basename(root),
    branch = branch(root),
    tabs = M.tabs(),
    welcome = M.welcome(),
    file = {
      path = vim.api.nvim_buf_get_name(buffer),
      filetype = vim.bo[buffer].filetype,
      modified = vim.bo[buffer].modified,
      editing = vim.bo[buffer].buftype == "",
    },
    mode = mode_names[vim.api.nvim_get_mode().mode:sub(1, 1)] or "Ready",
    problems = workspace,
    tools = clients,
    recent = recent,
    claude = M.claude(),
    dark = vim.o.background == "dark",
  }
end

function M.cursor()
  local cursor = vim.api.nvim_win_get_cursor(0)
  return { line = cursor[1], column = cursor[2] + 1 }
end

function M.push()
  if not M.enabled() then
    return
  end
  local state = M.state()
  local encoded = vim.json.encode(state)
  if encoded ~= last_state then
    last_state = encoded
    send("state", state)
  end
  send("cursor", M.cursor())
end

function M.queue_cursor()
  if cursor_timer then
    cursor_timer:stop()
  else
    cursor_timer = vim.uv.new_timer()
  end
  cursor_timer:start(
    M.delay,
    0,
    vim.schedule_wrap(function()
      if M.enabled() then
        send("cursor", M.cursor())
      end
    end)
  )
end

function M.queue()
  if timer then
    timer:stop()
  else
    timer = vim.uv.new_timer()
  end
  timer:start(M.delay, 0, vim.schedule_wrap(M.push))
end

function M.commands()
  local list = {}
  for _, menu in ipairs(require("darkmatter.menus").items) do
    for _, item in ipairs(menu.items) do
      list[#list + 1] = { menu = menu.label, name = item[1], about = item.about or "", shortcut = item[3] or "" }
    end
  end
  return list
end

function M.theme()
  local theme = require("darkmatter.preview").theme()
  local readable = require("darkmatter.readable")
  local page = tonumber(theme.page:sub(2), 16)
  local function role(name, fallback)
    local color = vim.api.nvim_get_hl(0, { name = name, link = false }).fg or fallback
    return ("#%06x"):format(readable.lift(color, page, 4.5))
  end
  theme.error = role("DiagnosticError", 0xe06c75)
  theme.warning = role("DiagnosticWarn", 0xe5c07b)
  theme.success = role("DiagnosticOk", 0x98c379)
  send("theme", theme)
end

function M.look()
  send("look", { name = require("darkmatter.look").current() })
end

function M.gallery_fonts(downloading)
  local fonts = require("darkmatter.fonts")
  fonts.installed(function(families)
    local installed, downloads = fonts.choices(families)
    send("gallery_fonts", { installed = installed, downloads = downloads, downloading = downloading or "" })
  end)
end

function M.gallery(tab)
  if not channel() then
    return false
  end
  local gallery = require("darkmatter.gallery")
  local function themes()
    send("gallery", { tab = tab, themes = gallery.themes(), theme = require("darkmatter.themes").current() })
  end
  if #gallery.missing() > 0 then
    send("gallery", { tab = tab, loading = true, theme = require("darkmatter.themes").current() })
    vim.defer_fn(themes, 80)
  else
    themes()
  end
  send("gallery_font", require("darkmatter.fonts").settings())
  M.gallery_fonts()
  return true
end

function M.inside(root, path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  local real = vim.uv.fs_realpath(path)
  local real_root = vim.uv.fs_realpath(root)
  if not real or not real_root then
    return nil
  end
  if real ~= real_root and real:sub(1, #real_root + 1) ~= real_root .. "/" then
    return nil
  end
  return real
end

local function editor_window()
  local current = vim.api.nvim_get_current_win()
  if
    vim.api.nvim_win_get_config(current).relative == "" and vim.bo[vim.api.nvim_win_get_buf(current)].buftype == ""
  then
    return current
  end
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if
      vim.api.nvim_win_get_config(window).relative == "" and vim.bo[vim.api.nvim_win_get_buf(window)].buftype == ""
    then
      return window
    end
  end
  return current
end

local function show(path)
  vim.api.nvim_set_current_win(editor_window())
  local buffer = vim.fn.bufnr(path)
  if buffer > 0 and vim.api.nvim_buf_is_loaded(buffer) then
    vim.api.nvim_win_set_buf(0, buffer)
  else
    vim.cmd.edit(vim.fn.fnameescape(path))
  end
end

local loaded_extensions

function M.extensions()
  local extensions = require("darkmatter.extensions")
  local installed = extensions.installed()
  local items = {}
  for _, item in ipairs(require("darkmatter.catalog").items) do
    local ok, icon, group = pcall(extensions.icon, item)
    local color = ok and group and vim.api.nvim_get_hl(0, { name = group, link = false }).fg
    items[#items + 1] = {
      id = item.id,
      name = item.name,
      category = item.category,
      about = item.about,
      installed = installed[item.module] == true,
      included = item.default == true,
      needs = item.needs or vim.NIL,
      types = item.ft and (type(item.ft) == "table" and item.ft or { item.ft }) or {},
      icon = ok and icon or "",
      color = color and ("#%06x"):format(color) or vim.NIL,
    }
  end
  return { items = items, changed = not vim.deep_equal(loaded_extensions or installed, installed) }
end

M.guide_groups = {
  { name = "Getting started", guides = { "install", "window", "guide" } },
  { name = "Using Darkmatter", guides = { "shortcuts", "menus", "extensions", "themes", "settings" } },
  { name = "How it works", guides = { "how-it-works", "security", "development", "benchmarks" } },
}

local function guide_path(name)
  return vim.fs.joinpath(vim.fn.resolve(vim.fn.stdpath("config")), "docs", name .. ".md")
end

local function read_guide(name)
  local file = io.open(guide_path(name), "r")
  if not file then
    return nil
  end
  local text = file:read("*a")
  file:close()
  return text
end

function M.library(current)
  local guides = {}
  for _, group in ipairs(M.guide_groups) do
    for _, name in ipairs(group.guides) do
      local text = read_guide(name)
      if text then
        local title = text:match("^#%s+([^\n]+)") or name
        guides[#guides + 1] = { name = name, title = title, group = group.name, text = text }
      end
    end
  end
  return { current = current, guides = guides }
end

local function is_guide(name)
  for _, group in ipairs(M.guide_groups) do
    if vim.tbl_contains(group.guides, name) then
      return true
    end
  end
  return false
end

function M.open_guide(name)
  name = is_guide(name) and name or "window"
  local path = guide_path(name)
  if vim.fn.filereadable(path) == 0 then
    return vim.notify("The guide is missing. Update Darkmatter to get it back.", vim.log.levels.WARN)
  end
  if require("darkmatter.preview").document(path, M.library(name)) then
    return
  end
  vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
  vim.cmd.view(vim.fn.fnameescape(path))
end

function M.relaunch()
  if not channel() then
    return false
  end
  require("darkmatter.app_session").save()
  send("relaunch", { root = vim.fn.getcwd() })
  return true
end

function M.tour()
  if not channel() then
    return vim.notify("The tour runs in the Darkmatter window: darkmatter --desktop")
  end
  send("tour", {})
end

local function send_extensions()
  send("extensions", M.extensions())
end

M.actions = {
  open_file = function(args)
    local path = M.inside(vim.fn.getcwd(), args.path)
    if not path or vim.fn.isdirectory(path) == 1 then
      return vim.notify("That file is not in this project.", vim.log.levels.WARN)
    end
    show(path)
  end,
  open_project = function(args)
    if type(args.path) == "string" and vim.fn.isdirectory(args.path) == 1 then
      require("darkmatter.projects").open(args.path)
    end
  end,
  switch = function(args)
    local buffer = tonumber(args.id)
    if buffer and vim.api.nvim_buf_is_valid(buffer) then
      local window = editor_window()
      vim.api.nvim_set_current_win(window)
      vim.api.nvim_win_set_buf(window, buffer)
    end
  end,
  close = function(args)
    local buffer = tonumber(args.id)
    if buffer and vim.api.nvim_buf_is_valid(buffer) then
      require("darkmatter.tabs").close(buffer, editor_window())
    end
  end,
  close_group = function(args)
    if vim.tbl_contains(require("darkmatter.tabs").groups, args.which) then
      require("darkmatter.tabs").close_group(args.which, tonumber(args.id))
    end
  end,
  new_file = function()
    vim.api.nvim_set_current_win(editor_window())
    vim.cmd.enew()
  end,
  save = function()
    vim.cmd("silent! write")
  end,
  command = function(args)
    local action = require("darkmatter.menus").action(args.menu, args.name)
    if action then
      action()
    end
  end,
  claude = function(args)
    local names = {
      toggle = "Open or Close Claude",
      continue = "Continue Last Chat",
      share = "Share This File",
    }
    local name = names[args.what]
    if name then
      if args.what == "share" then
        vim.api.nvim_set_current_win(editor_window())
      end
      require("darkmatter.menus").action("Claude", name)()
    end
  end,
  review = function(args)
    local window = review_window()
    if not window or (args.answer ~= "accept" and args.answer ~= "reject") then
      return
    end
    vim.api.nvim_set_current_win(window)
    vim.cmd(args.answer == "accept" and "ClaudeCodeDiffAccept" or "ClaudeCodeDiffDeny")
  end,
  show_changes = function(args)
    local path = M.inside(vim.fn.getcwd(), args.path)
    if not path then
      return
    end
    show(path)
    require("darkmatter.changes").open(path)
  end,
  back = function()
    vim.api.nvim_set_current_win(editor_window())
    vim.cmd([[execute "normal! \<C-o>"]])
  end,
  forward = function()
    vim.api.nvim_set_current_win(editor_window())
    vim.cmd([[execute "normal! \<C-i>"]])
  end,
  moved = function(args)
    if type(args.from) == "string" and type(args.to) == "string" then
      M.follow(args.from, args.to)
    end
  end,
  removed = function(args)
    if type(args.path) == "string" then
      M.forget(args.path)
    end
  end,
  split = function(args)
    local buffer = tonumber(args.id)
    local commands =
      { left = "leftabove vsplit", right = "rightbelow vsplit", top = "leftabove split", bottom = "rightbelow split" }
    if not (buffer and vim.api.nvim_buf_is_valid(buffer) and commands[args.side]) then
      return
    end
    vim.api.nvim_set_current_win(editor_window())
    vim.cmd(commands[args.side])
    vim.api.nvim_win_set_buf(0, buffer)
  end,
  extensions = function()
    send_extensions()
  end,
  extension = function(args)
    local item = type(args.id) == "string" and require("darkmatter.catalog").find(args.id)
    if not item then
      return
    end
    require("darkmatter.extensions").set(item, args.enabled == true)
    send_extensions()
  end,
  show_commit = function(args)
    local hash = type(args) == "table" and args.hash
    if type(hash) ~= "string" or not hash:match("^%x+$") then
      return
    end
    vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
    local has_parent = vim
      .system({ "git", "rev-parse", "--verify", "--quiet", hash .. "^" }, { cwd = vim.fn.getcwd() })
      :wait(2000).code == 0
    if has_parent and vim.fn.exists(":DiffviewOpen") == 2 then
      return vim.cmd("DiffviewOpen " .. hash .. "^!")
    end
    local shown = vim
      .system({ "git", "show", "--stat", "--patch", hash }, { cwd = vim.fn.getcwd(), text = true })
      :wait(5000)
    local buffer = vim.api.nvim_create_buf(true, true)
    vim.api.nvim_buf_set_lines(buffer, 0, -1, false, vim.split(shown.stdout or "", "\n", { plain = true }))
    vim.bo[buffer].filetype = "git"
    vim.bo[buffer].modifiable = false
    pcall(vim.api.nvim_buf_set_name, buffer, "commit " .. hash:sub(1, 8))
    vim.api.nvim_set_current_buf(buffer)
  end,
  open_guide = function(args)
    M.open_guide(type(args) == "table" and args.name or "window")
  end,
  set_look = function(args)
    require("darkmatter.look").set(args.name)
  end,
  gallery_theme = function(args)
    local themes = require("darkmatter.themes")
    if type(args.id) == "string" and themes.find(args.id) then
      themes.save(args.id)
      send("gallery_theme", { id = themes.current() })
    end
  end,
  gallery_font = function(args)
    local fonts = require("darkmatter.fonts")
    local changes = {}
    if type(args.family) == "string" and args.family ~= "" then
      changes.family = args.family
    end
    if tonumber(args.size) then
      changes.size = tonumber(args.size)
    end
    if next(changes) then
      send("gallery_font", vim.tbl_extend("force", fonts.save(changes), { change = tonumber(args.change) }))
    end
  end,
  gallery_download = function(args)
    local fonts = require("darkmatter.fonts")
    local download = type(args.id) == "string" and fonts.find_download(args.id)
    if not download then
      return
    end
    M.gallery_fonts(download.id)
    fonts.install(download, function(family, problem)
      if family then
        send("gallery_font", fonts.save({ family = family }))
        vim.notify("Font: " .. family)
      else
        vim.notify(problem, vim.log.levels.ERROR)
      end
      M.gallery_fonts()
    end)
  end,
  close_map = function()
    require("darkmatter.map.window").stop()
    require("darkmatter.html_preview").stop()
  end,
  apply_extensions = function()
    require("darkmatter.maintenance").sync()
  end,
  ready = function()
    last_state = nil
    send("commands", { items = M.commands() })
    M.theme()
    M.look()
    M.push()
  end,
}

local function under(path, folder)
  return path == folder or path:sub(1, #folder + 1) == folder .. "/"
end

function M.follow(from, to)
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buffer)
    if vim.bo[buffer].buftype == "" and name ~= "" and under(name, from) then
      local target = to .. name:sub(#from + 1)
      if vim.bo[buffer].modified then
        vim.api.nvim_buf_set_name(buffer, target)
      else
        local windows = vim.fn.win_findbuf(buffer)
        if #windows == 0 then
          vim.bo[vim.fn.bufadd(target)].buflisted = true
        end
        for _, window in ipairs(windows) do
          vim.api.nvim_win_call(window, function()
            vim.cmd.edit(vim.fn.fnameescape(target))
          end)
        end
        if vim.api.nvim_buf_is_valid(buffer) then
          vim.api.nvim_buf_delete(buffer, { force = true })
        end
      end
    end
  end
end

function M.forget(path)
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buffer)
    if vim.bo[buffer].buftype == "" and name ~= "" and under(name, path) and not vim.bo[buffer].modified then
      require("darkmatter.tabs").close(buffer, editor_window())
    end
  end
end

function M.action(name, args)
  local action = M.actions[name]
  if not action then
    return
  end
  vim.schedule(function()
    local ok, message = pcall(action, type(args) == "table" and args or {})
    if not ok then
      vim.notify(tostring(message), vim.log.levels.ERROR)
    end
    M.queue()
  end)
end

function M.swap_choice(info, alive)
  local pid = tonumber(info.pid) or 0
  if pid > 0 and pid ~= vim.fn.getpid() and alive(pid) then
    return "o"
  end
  if info.dirty == 1 then
    return "r"
  end
  return "d"
end

local function alive(pid)
  return vim.uv.kill(pid, 0) == 0
end

local function on_swap(event)
  local swap = vim.v.swapname
  local choice = M.swap_choice(vim.fn.swapinfo(swap), alive)
  vim.v.swapchoice = choice
  local name = vim.fs.basename(event.file)
  vim.schedule(function()
    if choice == "o" then
      vim.notify(name .. " is open in another window, so it opened read-only.", vim.log.levels.WARN)
    elseif choice == "r" then
      vim.fn.delete(swap)
      if vim.api.nvim_buf_is_valid(event.buf) then
        vim.api.nvim_buf_call(event.buf, function()
          vim.cmd("setlocal noswapfile")
          vim.cmd("setlocal swapfile")
        end)
      end
      vim.notify("Recovered unsaved changes to " .. name .. ". Save to keep them.")
    end
  end)
end

function M.hide_chrome()
  vim.o.showtabline = 0
  vim.o.tabline = ""
  vim.o.laststatus = 0
  vim.o.statusline = "%#WinSeparator#%{repeat('─', winwidth(0))}"
  vim.o.ruler = false
  vim.o.showmode = false
  vim.o.cmdheight = 1
  vim.o.fillchars = "eob: ,vert:│"
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    vim.wo[window].winbar = ""
  end
end

function M.setup()
  if not M.enabled() then
    return
  end
  loaded_extensions = require("darkmatter.extensions").installed()
  M.hide_chrome()
  local group = vim.api.nvim_create_augroup("darkmatter_app_ui", { clear = true })
  vim.api.nvim_create_autocmd({
    "BufEnter",
    "BufAdd",
    "BufDelete",
    "BufWipeout",
    "BufModifiedSet",
    "BufWritePost",
    "ModeChanged",
    "DiagnosticChanged",
    "LspAttach",
    "LspDetach",
    "WinEnter",
    "WinClosed",
    "WinResized",
    "TermOpen",
    "TermClose",
  }, { group = group, callback = M.queue })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "ClaudeCodeDiffOpened", "ClaudeCodeDiffClosed", "ClaudeCodeSendComplete" },
    callback = function(event)
      local data = type(event.data) == "table" and event.data or {}
      if data.tab_name then
        reviews[data.tab_name] = event.match == "ClaudeCodeDiffOpened" and data.file_path or nil
      end
      M.queue()
    end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, { group = group, callback = M.queue_cursor })
  vim.api.nvim_create_autocmd("SwapExists", { group = group, callback = on_swap })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      branches = {}
      M.queue()
    end,
  })
  vim.api.nvim_create_autocmd({ "ColorScheme", "OptionSet" }, {
    group = group,
    pattern = { "*", "background" },
    callback = vim.schedule_wrap(M.theme),
  })
  vim.api.nvim_create_autocmd({ "VimEnter", "UIEnter" }, {
    group = group,
    callback = vim.schedule_wrap(function()
      M.hide_chrome()
      M.actions.ready()
    end),
  })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinNew" }, {
    group = group,
    callback = function()
      vim.wo.winbar = ""
    end,
  })
end

return M
