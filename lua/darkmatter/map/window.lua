local graph_of = require("darkmatter.map.graph")

local M = {}

local current
local opening
local answer_within = 20000
local browsers = {
  { "brave", { "brave-browser", "brave" } },
  { "chrome", { "google-chrome", "google-chrome-stable" } },
  { "chromium", { "chromium", "chromium-browser" } },
  { "edge", { "microsoft-edge", "microsoft-edge-stable" } },
}

local function hex(color)
  return color and ("#%06x"):format(color)
end

local function theme()
  local readable = require("darkmatter.readable")
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local normal = get("Normal")
  local page = normal.bg or (vim.o.background == "light" and 0xffffff or 0x1a1b26)
  local dark = readable.contrast(page, 0xffffff) > readable.contrast(page, 0x000000)
  local ink = readable.lift(normal.fg or (dark and 0xefefef or 0x191919), page, 7)
  return {
    motion = require("darkmatter.motion").level().map,
    dark = dark,
    page = hex(page),
    ink = hex(ink),
    quiet = hex(readable.lift(get("Comment").fg or ink, page, 4.6)),
    accent = hex(readable.lift(get("Function").fg or ink, page, 4.6)),
  }
end

local function here()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or path == "" then
    return
  end
  return current.graph.position[vim.fs.relpath(current.root, path) or ""]
end

local function fresh(query)
  return tonumber(query.version) == current.version
end

local function file_of(query)
  local index = tonumber(query.file)
  return index and current.graph.files[index] and index or nil
end

local function opened(message, level)
  if opening then
    opening.done(message, level)
    opening = nil
  end
end

local handlers = {}

handlers["/theme"] = function()
  return 200, theme()
end

handlers["/data"] = function()
  opened()
  local graph = current.graph
  local links, tests, area_of, legend = {}, {}, {}, {}
  for from, targets in ipairs(graph.uses) do
    for to, edge in pairs(targets) do
      links[#links + 1] = { from, to, edge.names or {} }
    end
  end
  for index, path in ipairs(graph.files) do
    tests[index] = graph_of.is_test(path)
  end
  for number, area in ipairs(graph_of.areas(graph, "")) do
    legend[number] = { path = area.path, count = area.count }
    for _, index in ipairs(area.files) do
      area_of[index] = number
    end
  end
  return 200,
    {
      version = current.version,
      name = vim.fs.basename(current.root),
      files = graph.files,
      labels = graph.labels,
      links = links,
      tests = tests,
      area_of = area_of,
      legend = legend,
      here = here(),
      start = current.start,
      theme = theme(),
    }
end

handlers["/area"] = function(query)
  if not fresh(query) then
    return 409
  end
  local graph, path = current.graph, query.path or ""
  local areas = {}
  for number, area in ipairs(graph_of.areas(graph, path)) do
    local uses = {}
    for to, count in pairs(area.uses) do
      uses[#uses + 1] = { to = to, count = count }
    end
    areas[number] = { path = area.path, loose = area.loose or false, files = area.files, uses = uses }
  end
  return 200,
    {
      areas = areas,
      most_used = graph_of.most_used(graph, path, 8),
      starts = graph_of.starting_points(graph, path, 8),
      circles = graph_of.circles(graph, path),
    }
end

handlers["/file"] = function(query)
  local index = file_of(query)
  if not fresh(query) or not index then
    return 409
  end
  local related = {}
  for _, match in ipairs(vim.list_slice(graph_of.related(current.graph, index), 1, 8)) do
    related[#related + 1] = { file = match.file, why = match.reasons[1].text }
  end
  return 200, { related = related }
end

handlers["/open"] = function(query)
  local index = file_of(query)
  if not fresh(query) or not index then
    return 409
  end
  local path = vim.fs.joinpath(current.root, current.graph.files[index])
  if vim.fn.filereadable(path) == 0 then
    return 404
  end
  vim.schedule(function()
    vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
    local ok, problem = pcall(vim.cmd.edit, { args = { path }, magic = { file = false, bar = false } })
    if not ok then
      return vim.notify("The file could not be opened.\n" .. tostring(problem), vim.log.levels.WARN)
    end
    if vim.g.neovide then
      pcall(vim.cmd, "NeovideFocus")
    end
  end)
  return 200
end

function M.available()
  if vim.env.SSH_TTY or #vim.api.nvim_list_uis() == 0 then
    return false
  end
  return vim.fn.has("mac") == 1 or vim.env.WAYLAND_DISPLAY ~= nil or vim.env.DISPLAY ~= nil
end

local shown = nil

local function hide()
  local channel = shown and vim.g.darkmatter_app == 1 and require("darkmatter.preview").window_channel()
  if channel then
    vim.rpcnotify(channel, "darkmatter_app", { kind = "close", url = shown })
  end
  shown = nil
end

local function show(address)
  local channel = vim.g.darkmatter_app == 1 and require("darkmatter.preview").window_channel()
  if channel then
    shown = address
    return vim.rpcnotify(
      channel,
      "darkmatter_app",
      { kind = "open", url = address, root = current.root, title = "Code Map" }
    )
  end
  if vim.env.DARKMATTER_MAP_BROWSER then
    return vim.system({ vim.env.DARKMATTER_MAP_BROWSER, address }, { detach = true })
  end
  if vim.fn.has("mac") == 0 and vim.fn.executable("xdg-settings") == 1 then
    local default = vim.system({ "xdg-settings", "get", "default-web-browser" }, { text = true }):wait(2000).stdout
      or ""
    for _, browser in ipairs(browsers) do
      for _, program in ipairs(default:find(browser[1], 1, true) and browser[2] or {}) do
        if vim.fn.executable(program) == 1 then
          return vim.system({ program, "--app=" .. address, "--window-size=1440,900" }, { detach = true })
        end
      end
    end
  end
  vim.ui.open(address)
end

local function update(graph)
  if not current or current.graph == graph or require("darkmatter.map").root_of(graph) ~= current.root then
    return
  end
  current.graph = graph
  current.version = current.version + 1
  current.server:tell({ kind = "data" })
end

local function follow()
  local group = vim.api.nvim_create_augroup("darkmatter_map_window", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function()
      if vim.bo.buftype == "" then
        current.server:tell({ kind = "here", file = here(), version = current.version })
      end
    end,
  })
  local repaint = vim.schedule_wrap(function()
    if current then
      current.server:tell({ kind = "theme", theme = theme() })
    end
  end)
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = repaint })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "DarkmatterMotion", callback = repaint })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = Snacks.util.debounce(function()
      if current then
        require("darkmatter.map").load(current.root, update)
      end
    end, { ms = 1500 }),
  })
end

function M.stop()
  if current then
    current.server:stop()
  end
end

local function expect_answer()
  opened()
  local job = require("darkmatter.busy").start("Opening the Code Map")
  opening = job
  return job
end

function M.open(root, relative)
  local job = expect_answer()
  if current and current.root ~= root then
    M.stop()
    current = nil
  end
  local function start(graph)
    if not current then
      local opened = { root = root, graph = graph, version = 1 }
      opened.server = require("darkmatter.map.server").start(handlers, function()
        if current == opened then
          current = nil
          pcall(vim.api.nvim_del_augroup_by_name, "darkmatter_map_window")
          vim.schedule(hide)
        end
      end)
      current = opened
      follow()
    else
      update(graph)
    end
    current.start = relative and graph.position[relative] or nil
    job.say("Opening the Code Map")
    show(current.server:new_ticket())
    vim.defer_fn(function()
      if opening == job then
        opened("The Code Map did not open. Check your browser, then try again.", vim.log.levels.WARN)
      end
    end, answer_within)
  end
  local map = require("darkmatter.map")
  local known = map.remembered(root)
  if known then
    start(known)
    return map.load(root, update)
  end
  job.say("Reading the project")
  map.load(root, start, function()
    if opening == job then
      opened()
    end
  end)
end

return M
