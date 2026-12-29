local graph_of = require("darkmatter.map.graph")

local M = {}

local corners = {
  NS = "│",
  EW = "─",
  SW = "╮",
  NW = "╯",
  SE = "╭",
  NE = "╰",
  NSW = "┤",
  NSE = "├",
  SEW = "┬",
  NEW = "┴",
  NSEW = "┼",
}
local space = vim.api.nvim_create_namespace("darkmatter_map")

local cache
local state

local function width_of(text)
  return vim.api.nvim_strwidth(text)
end

local function cut(text, room)
  if width_of(text) <= room then
    return text
  end
  return room > 1 and vim.fn.strcharpart(text, 0, room - 1) .. "…" or ""
end

local function pad(text, room)
  text = cut(text, room)
  return text .. (" "):rep(room - width_of(text))
end

local function pad_left(text, room)
  text = cut(text, room)
  return (" "):rep(room - width_of(text)) .. text
end

local function name_of(path)
  return path:match("[^/]*$")
end

local function folder_of(path)
  return path:match("^(.*)/[^/]*$") or "project folder"
end

local function plural(count, word)
  return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

local Canvas = {}
Canvas.__index = Canvas

function Canvas.new(width)
  return setmetatable({ width = width, lines = {}, marks = {}, regions = {} }, Canvas)
end

function Canvas:row(parts)
  local text, column, bytes = {}, 1, 0
  local row = #self.lines + 1
  for _, part in ipairs(parts or {}) do
    local value = part[1]
    local width = width_of(value)
    if part[2] then
      self.marks[#self.marks + 1] = { row = row, first = bytes, last = bytes + #value, group = part[2] }
    end
    if part[3] and width > 0 then
      self.regions[#self.regions + 1] =
        { row = row, first = column, last = column + width - 1, byte = bytes, action = part[3] }
    end
    text[#text + 1] = value
    column, bytes = column + width, bytes + #value
  end
  self.lines[row] = table.concat(text)
end

local function show_file(path)
  return function()
    M.go({ kind = "file", path = path })
  end
end

local function show_area(path)
  return function()
    M.go({ kind = "area", path = path })
  end
end

local function pick(title, indexes)
  return function()
    M.pick(title, indexes)
  end
end

function M.connector(rows, middle, first, last, link_side)
  local result = {}
  local top, bottom = math.min(first, middle), math.max(last, middle)
  for row = 1, rows do
    local linked = row >= first and row <= last
    local directions = ""
    if row > top and row <= bottom then
      directions = directions .. "N"
    end
    if row >= top and row < bottom then
      directions = directions .. "S"
    end
    local east = link_side == "E" and linked or link_side == "W" and row == middle
    local west = link_side == "W" and linked or link_side == "E" and row == middle
    directions = directions .. (east and "E" or "") .. (west and "W" or "")
    result[row] = corners[directions] or " "
  end
  return result
end

local function limited(neighbours, room)
  if #neighbours <= room then
    return neighbours, 0
  end
  return vim.list_slice(neighbours, 1, room - 1), #neighbours - room + 1
end

local function toolbar(canvas, view)
  local parts = { { " " } }
  local function button(label, action)
    parts[#parts + 1] = { " " .. label .. " ", "DarkmatterMapButton", action }
    parts[#parts + 1] = { " " }
  end
  button("Whole Project", show_area(""))
  if state and #state.history > 0 then
    button("‹ Back", M.back)
  end
  button("Find a File", M.find)
  if view.kind == "file" then
    button("Open This File", M.open_file)
  elseif view.path ~= "" then
    button("↑ Up", show_area(view.path:match("^(.*)/[^/]*$") or ""))
  end
  local used = vim.iter(parts):fold(0, function(sum, part)
    return sum + width_of(part[1])
  end)
  parts[#parts + 1] = { (" "):rep(canvas.width - used - 4) }
  parts[#parts + 1] = { " × ", "DarkmatterMapButton", M.close }
  canvas:row(parts)
  canvas:row()
end

local function neighbour_parts(graph, item, width, near_left)
  local path = graph.files[item.file]
  local name = " " .. graph.labels[item.file] .. " "
  local names = table.concat(item.names, ", ")
  local group = item.test and "DarkmatterMapQuiet" or "DarkmatterMapFile"
  name = cut(name, math.max(12, math.floor(width * 0.5)))
  local rest = width - width_of(name)
  local label = cut(names, math.floor(rest * 0.5))
  local folder = cut(folder_of(path), rest - width_of(label) - 2)
  local gap = (" "):rep(rest - width_of(label) - width_of(folder))
  if near_left then
    return {
      { label, "DarkmatterMapName" },
      { " " },
      { name, group, show_file(path) },
      { cut(folder, rest - width_of(label) - 1), "DarkmatterMapQuiet" },
    }
  end
  return { { name, group, show_file(path) }, { folder, "DarkmatterMapQuiet" }, { gap }, { label, "DarkmatterMapName" } }
end

local function draw_file(canvas, graph, view, height)
  local index = graph.position[view.path]
  local width = canvas.width
  local before = graph_of.neighbours(graph, index, "used_by")
  local after = graph_of.neighbours(graph, index, "uses")
  local related = vim.list_slice(graph_of.related(graph, index), 1, 8)
  canvas:row({
    { "  " .. graph.labels[index], "DarkmatterMapTitle", M.open_file },
    { "  " .. folder_of(view.path), "DarkmatterMapQuiet" },
  })
  canvas:row()

  local center = math.min(width_of(graph.labels[index]) + 4, 40, math.floor(width * 0.3))
  local side = math.floor((width - center - 14) / 2)
  canvas:row({
    { pad("  USED BY " .. #before, side + 7 + center + 7), "DarkmatterMapHeading" },
    { "USES " .. #after, "DarkmatterMapHeading" },
  })
  canvas:row()

  local room = math.max(5, height - #canvas.lines - (#related > 0 and #related + 4 or 1))
  local left, left_more = limited(before, room)
  local right, right_more = limited(after, room)
  local left_count, right_count = #left + math.min(left_more, 1), #right + math.min(right_more, 1)
  local rows = math.max(3, left_count, right_count)
  local middle = math.ceil(rows / 2)
  local left_first = middle - math.ceil(left_count / 2) + 1
  local right_first = middle - math.ceil(right_count / 2) + 1
  left_first = math.max(1, math.min(left_first, rows - left_count + 1))
  right_first = math.max(1, math.min(right_first, rows - right_count + 1))
  local into = left_count > 0 and M.connector(rows, middle, left_first, left_first + left_count - 1, "W")
  local out = right_count > 0 and M.connector(rows, middle, right_first, right_first + right_count - 1, "E")

  for row = 1, rows do
    local parts = { { " " } }
    local left_item, right_item = left[row - left_first + 1], right[row - right_first + 1]
    local left_last = left_more > 0 and row == left_first + left_count - 1
    local right_last = right_more > 0 and row == right_first + right_count - 1
    if left_item then
      vim.list_extend(parts, neighbour_parts(graph, left_item, side - 1))
    elseif left_last then
      parts[#parts + 1] = {
        pad(" and " .. left_more .. " more…", side - 1),
        "DarkmatterMapMore",
        pick(
          "Used by",
          vim.tbl_map(function(item)
            return item.file
          end, before)
        ),
      }
    else
      local empty = left_count == 0 and row == middle and " Nothing uses this file" or ""
      parts[#parts + 1] = { pad(empty, side - 1), "DarkmatterMapQuiet" }
    end
    local linked = left_item or left_last
    parts[#parts + 1] = { linked and " ──" or "   ", "DarkmatterMapLine" }
    parts[#parts + 1] = { into and into[row] or " ", "DarkmatterMapLine" }
    parts[#parts + 1] = { into and row == middle and "─▶ " or "   ", "DarkmatterMapLine" }

    local name = cut(graph.labels[index], center - 4)
    if row == middle then
      parts[#parts + 1] = { "│ ", "DarkmatterMapBox" }
      parts[#parts + 1] = { pad(name, center - 4), "DarkmatterMapTitle", M.open_file }
      parts[#parts + 1] = { " │", "DarkmatterMapBox" }
    elseif row == middle - 1 then
      parts[#parts + 1] = { "╭" .. ("─"):rep(center - 2) .. "╮", "DarkmatterMapBox" }
    elseif row == middle + 1 then
      parts[#parts + 1] = { "╰" .. ("─"):rep(center - 2) .. "╯", "DarkmatterMapBox" }
    else
      parts[#parts + 1] = { (" "):rep(center) }
    end

    linked = right_item or right_last
    parts[#parts + 1] = { out and row == middle and " ──" or "   ", "DarkmatterMapLine" }
    parts[#parts + 1] = { out and out[row] or " ", "DarkmatterMapLine" }
    parts[#parts + 1] = { linked and "─▶ " or "   ", "DarkmatterMapLine" }
    if right_item then
      vim.list_extend(parts, neighbour_parts(graph, right_item, side - 1, true))
    elseif right_last then
      parts[#parts + 1] = {
        cut("and " .. right_more .. " more…", side - 1),
        "DarkmatterMapMore",
        pick(
          "Uses",
          vim.tbl_map(function(item)
            return item.file
          end, after)
        ),
      }
    elseif right_count == 0 and row == middle then
      parts[#parts + 1] = { cut("Uses no other project file", side - 1), "DarkmatterMapQuiet" }
    end
    canvas:row(parts)
  end

  if #related > 0 then
    canvas:row()
    canvas:row({ { "  GOES TOGETHER WITH", "DarkmatterMapHeading" } })
    canvas:row()
    local top = related[1].score
    local column = math.min(42, math.floor(width * 0.3))
    for _, match in ipairs(related) do
      local path = graph.files[match.file]
      local reasons = vim.tbl_map(function(reason)
        return reason.text
      end, match.reasons)
      local bar = math.max(1, math.floor(8 * match.score / top + 0.5))
      canvas:row({
        { "  " },
        { pad(("━"):rep(bar), 9), "DarkmatterMapBar" },
        { pad(" " .. graph.labels[match.file] .. " ", column), "DarkmatterMapFile", show_file(path) },
        { pad(folder_of(path), column), "DarkmatterMapQuiet" },
        { cut("  " .. table.concat(reasons, ", "), width - 2 * column - 12), "DarkmatterMapName" },
      })
    end
  end
end

local function ranked(graph, item, width, top)
  if not item then
    return { { (" "):rep(width) } }
  end
  local path = graph.files[item.file]
  local bar = math.max(1, math.floor(8 * item.count / top + 0.5))
  local name = cut(" " .. graph.labels[item.file] .. " ", width - 20)
  return {
    { "  " },
    { pad(("━"):rep(bar), 9), "DarkmatterMapBar" },
    { pad_left(tostring(item.count), 5), "DarkmatterMapName" },
    { name, "DarkmatterMapFile", show_file(path) },
    { pad(folder_of(path), width - 16 - width_of(name)), "DarkmatterMapQuiet" },
  }
end

local function draw_area(canvas, graph, view, height, root)
  local width = canvas.width
  local members = graph_of.inside(graph, view.path)
  local links = 0
  for _, index in ipairs(members) do
    links = links + graph_of.count(graph.uses[index])
  end
  local title = view.path == "" and vim.fs.basename(root) or view.path
  canvas:row({
    { "  " .. title, "DarkmatterMapTitle" },
    { "  " .. plural(#members, "file") .. " · " .. plural(links, "link"), "DarkmatterMapQuiet" },
  })
  canvas:row()

  local areas = graph_of.areas(graph, view.path)
  if #areas > 1 then
    canvas:row({ { "  AREAS", "DarkmatterMapHeading" }, { "  and what each one uses", "DarkmatterMapQuiet" } })
    canvas:row()
    local column = math.min(40, math.floor(width * 0.3))
    local prefix = view.path == "" and 0 or #view.path + 1
    local function short(path)
      return path == view.path and "files at the top" or path:sub(prefix + 1)
    end
    for _, area in ipairs(areas) do
      local targets = {}
      for path, count in pairs(area.uses) do
        targets[#targets + 1] = { path = path, count = count }
      end
      table.sort(targets, function(a, b)
        return a.count == b.count and a.path < b.path or a.count > b.count
      end)
      local parts = {
        { "  " },
        area.loose and { pad(" " .. short(area.path), column), "DarkmatterMapQuiet" }
          or { pad(" " .. short(area.path) .. " ", column), "DarkmatterMapFile", show_area(area.path) },
        { pad(("━"):rep(math.max(1, math.floor(16 * area.count / areas[1].count + 0.5))), 17), "DarkmatterMapBar" },
        { pad_left(tostring(area.count), 5) .. "  ", "DarkmatterMapName" },
      }
      local left = width - column - 28
      for number, target in ipairs(targets) do
        local label = (number == 1 and "─▶ " or "   ") .. short(target.path) .. " " .. target.count
        if width_of(label) > left then
          break
        end
        parts[#parts + 1] = { label, "DarkmatterMapQuiet", target.path ~= view.path and show_area(target.path) or nil }
        left = left - width_of(label)
      end
      canvas:row(parts)
    end
    canvas:row()
  end

  local half = math.floor(width / 2)
  local circles = graph_of.circles(graph, view.path)
  local room = math.max(5, height - #canvas.lines - (#circles > 0 and 6 or 3))
  local starts = graph_of.starting_points(graph, view.path, room)
  local most = #areas > 1 and graph_of.most_used(graph, view.path, room)
    or vim.tbl_map(function(index)
      return { file = index, count = graph_of.count(graph.used_by[index]) }
    end, members)
  if #areas <= 1 then
    table.sort(most, function(a, b)
      return a.count == b.count and a.file < b.file or a.count > b.count
    end)
  end
  local hidden = math.max(0, #most - room)
  most = vim.list_slice(most, 1, room)
  local heading = #areas > 1 and "  MOST USED" or "  FILES"
  canvas:row({
    { heading, "DarkmatterMapHeading" },
    { pad("  number = files that use it", half - width_of(heading)), "DarkmatterMapQuiet" },
    { #starts > 0 and "  GOOD PLACES TO START" or "", "DarkmatterMapHeading" },
    { #starts > 0 and "  number = files it leads to" or "", "DarkmatterMapQuiet" },
  })
  canvas:row()
  for row = 1, math.max(#most, #starts) do
    local parts = ranked(graph, most[row], half, math.max(1, most[1] and most[1].count or 1))
    vim.list_extend(parts, ranked(graph, starts[row], width - half, starts[1] and starts[1].count or 1))
    canvas:row(parts)
  end
  if hidden > 0 then
    canvas:row({ { "   and " .. hidden .. " more…", "DarkmatterMapMore", pick(title, members) } })
  end
  if #circles > 0 then
    canvas:row()
    canvas:row({
      { "  GOING ROUND IN CIRCLES", "DarkmatterMapHeading" },
      { "  " .. plural(#circles, "group") .. " of files that need each other", "DarkmatterMapQuiet" },
    })
    canvas:row()
    for _, circle in ipairs(vim.list_slice(circles, 1, 3)) do
      local parts = { { "  " } }
      for number, index in ipairs(vim.list_slice(circle, 1, 4)) do
        parts[#parts + 1] = { number > 1 and "◀▶" or "", "DarkmatterMapLine" }
        parts[#parts + 1] = { " " .. graph.labels[index] .. " ", "DarkmatterMapFile", show_file(graph.files[index]) }
      end
      parts[#parts + 1] = { #circle > 4 and " and " .. #circle - 4 .. " more" or "", "DarkmatterMapQuiet" }
      canvas:row(parts)
    end
  end
end

function M.draw(graph, view, width, height, root)
  local canvas = Canvas.new(width)
  toolbar(canvas, view)
  if view.kind == "file" and graph.position[view.path] then
    draw_file(canvas, graph, view, height)
  elseif #graph_of.inside(graph, view.path) > 0 then
    draw_area(canvas, graph, view, height, root)
  else
    canvas:row({ { "  No code Darkmatter can map here.", "DarkmatterMapQuiet" } })
    canvas:row({
      { "  It reads JavaScript, TypeScript, Vue, Svelte, Astro, CSS, Python, PHP, Lua and C.", "DarkmatterMapQuiet" },
    })
  end
  return canvas
end

local function is_open()
  return state and state.window and vim.api.nvim_win_is_valid(state.window)
end

local function render()
  if not is_open() then
    return
  end
  local buffer = vim.api.nvim_win_get_buf(state.window)
  local width, height = vim.api.nvim_win_get_width(state.window), vim.api.nvim_win_get_height(state.window)
  local canvas
  if cache and cache.root == state.root then
    if state.view.kind == "file" and not cache.graph.position[state.view.path] then
      vim.notify(name_of(state.view.path) .. " is not on the map. Showing the project.")
      state.view = { kind = "area", path = "" }
    end
    canvas = M.draw(cache.graph, state.view, width, height, state.root)
  else
    canvas = Canvas.new(width)
    canvas:row()
    canvas:row({ { "  Reading the project…", "DarkmatterMapQuiet" } })
  end
  state.canvas = canvas
  vim.bo[buffer].modifiable = true
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, canvas.lines)
  vim.bo[buffer].modifiable = false
  vim.api.nvim_buf_clear_namespace(buffer, space, 0, -1)
  for _, mark in ipairs(canvas.marks) do
    vim.api.nvim_buf_set_extmark(
      buffer,
      space,
      mark.row - 1,
      mark.first,
      { end_col = mark.last, hl_group = mark.group }
    )
  end
end

function M.go(view)
  if not is_open() then
    return
  end
  table.insert(state.history, state.view)
  state.view = view
  render()
  vim.api.nvim_win_set_cursor(state.window, { 1, 0 })
end

function M.back()
  local previous = table.remove(state.history)
  if previous then
    state.view = previous
    render()
  end
end

function M.close()
  if is_open() then
    vim.api.nvim_win_close(state.window, true)
  end
  if state and vim.api.nvim_win_is_valid(state.origin) then
    vim.api.nvim_set_current_win(state.origin)
  end
  state = nil
end

function M.open_file()
  local path = state.root .. "/" .. state.view.path
  M.close()
  vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
  vim.cmd("edit " .. vim.fn.fnameescape(path))
end

function M.pick(title, indexes)
  local graph = cache and cache.graph
  if not graph then
    return
  end
  local items = vim.tbl_map(function(index)
    local path = graph.files[index]
    return { text = path, path = path, count = graph_of.count(graph.used_by[index]) }
  end, indexes)
  Snacks.picker.pick({
    source = "darkmatter_map",
    title = title,
    items = items,
    layout = { preset = "vscode", layout = { width = 0.7, min_width = 90, zindex = 60 } },
    format = function(item)
      return {
        { Snacks.picker.util.align(name_of(item.path), 40), "Normal" },
        { Snacks.picker.util.align("used by " .. item.count, 13), "Special" },
        { folder_of(item.path), "Comment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          if is_open() then
            vim.api.nvim_set_current_win(state.window)
            vim.cmd.stopinsert()
          end
          M.go({ kind = "file", path = item.path })
        end)
      end
    end,
  })
end

function M.find()
  local indexes = {}
  for index in ipairs(cache and cache.graph.files or {}) do
    indexes[index] = index
  end
  M.pick("Find a File on the Map", indexes)
end

local function act(row, column)
  for _, region in ipairs(state.canvas.regions) do
    if region.row == row and column >= region.first and column <= region.last then
      vim.schedule(region.action)
      return true
    end
  end
end

local function press()
  local row = vim.api.nvim_win_get_cursor(state.window)[1]
  if not act(row, vim.fn.virtcol(".")) then
    local first = vim.iter(state.canvas.regions):find(function(region)
      return region.row == row
    end)
    if first then
      first.action()
    end
  end
end

local function step(by)
  return function()
    local regions = state.canvas.regions
    local cursor = vim.api.nvim_win_get_cursor(state.window)
    local best = by > 0 and 1 or #regions
    for index = by > 0 and 1 or #regions, by > 0 and #regions or 1, by do
      local region = regions[index]
      local ahead = region.row == cursor[1] and region.byte - cursor[2] or (region.row - cursor[1]) * 10000
      if ahead * by > 0 then
        best = index
        break
      end
    end
    if regions[best] then
      vim.api.nvim_win_set_cursor(state.window, { regions[best].row, regions[best].byte })
    end
  end
end

local function click()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= state.window then
    M.close()
    return vim.api.nvim_feedkeys(vim.keycode("<LeftMouse>"), "ni", false)
  end
  require("darkmatter.panels").swallow_release()
  if mouse.line > 0 and mouse.line == mouse.winrow - 1 + vim.fn.line("w0", state.window) - 1 then
    act(mouse.line, mouse.wincol - 1)
  end
end

local function area()
  local width = math.min(200, math.floor(vim.o.columns * 0.94))
  local height = math.max(10, vim.o.lines - 6)
  return {
    relative = "editor",
    row = 1,
    col = math.floor((vim.o.columns - width) / 2) - 1,
    width = width,
    height = height,
  }
end

local function cache_file(root)
  return vim.fn.stdpath("cache") .. "/darkmatter-map/" .. vim.fn.sha256(root) .. ".json"
end

local function keep(root, raw)
  local path = cache_file(root)
  vim.fn.mkdir(vim.fs.dirname(path), "p", "0700")
  local waiting = path .. "." .. vim.uv.os_getpid()
  local file = vim.uv.fs_open(waiting, "w", tonumber("600", 8))
  if file then
    vim.uv.fs_write(file, raw)
    vim.uv.fs_close(file)
    vim.uv.fs_rename(waiting, path)
  end
end

local function sound(data)
  if type(data) ~= "table" or type(data.files) ~= "table" or type(data.edges) ~= "table" then
    return false
  end
  local count = #data.files
  for _, path in ipairs(data.files) do
    if type(path) ~= "string" or path:sub(1, 1) == "/" or vim.tbl_contains(vim.split(path, "/"), "..") then
      return false
    end
  end
  return vim.iter(data.edges):all(function(edge)
    return data.files[edge.from] ~= nil and data.files[edge.to] ~= nil and edge.from <= count and edge.to <= count
  end)
end

function M.remembered(root)
  if cache and cache.root == root then
    return cache.graph
  end
  local file = io.open(cache_file(root), "rb")
  if not file then
    return
  end
  local raw = file:read("*a")
  file:close()
  local ok, data = pcall(vim.json.decode, raw)
  if not ok or not sound(data) then
    return
  end
  cache = { root = root, raw = raw, graph = graph_of.build(data) }
  return cache.graph
end

function M.root_of(graph)
  return cache and cache.graph == graph and cache.root or nil
end

function M.load(root, done, failed)
  local arguments = { vim.v.progpath, "--clean", "-l", vim.fn.stdpath("config") .. "/lua/darkmatter/map/run.lua", root }
  vim.system(arguments, { text = true, timeout = 60000 }, function(result)
    local ok, data = pcall(vim.json.decode, result.stdout or "")
    vim.schedule(function()
      if result.code ~= 0 or not ok then
        if failed then
          failed()
        end
        return vim.notify("The project could not be read.\n" .. (result.stderr or ""), vim.log.levels.ERROR)
      end
      if not (cache and cache.root == root and cache.raw == result.stdout) then
        cache = { root = root, raw = result.stdout, graph = graph_of.build(data) }
        keep(root, result.stdout)
      end
      done(cache.graph)
    end)
  end)
end

local function refresh(root)
  M.load(root, function()
    if is_open() and state.root == root then
      render()
    end
  end, function()
    if is_open() and not (cache and cache.root == root) then
      M.close()
    end
  end)
end

local function project()
  local root = vim.fs.normalize(vim.fn.getcwd())
  if root == vim.fs.normalize(vim.uv.os_homedir()) then
    return vim.notify("Open a project first. The home folder is too large to map.")
  end
  if vim.fn.executable("rg") == 0 then
    return vim.notify("The Code Map needs ripgrep (rg).", vim.log.levels.WARN)
  end
  return root
end

function M.open(path)
  local window = require("darkmatter.map.window")
  if not window.available() then
    return M.open_text(path)
  end
  local root = project()
  if root then
    window.open(root, path and vim.fs.relpath(root, path))
  end
end

function M.open_text(path)
  local root = project()
  if not root then
    return
  end
  if is_open() then
    M.close()
  end
  local relative = path and vim.fs.relpath(root, path)
  vim.cmd.stopinsert()
  local origin = vim.api.nvim_get_current_win()
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[buffer].bufhidden = "wipe"
  vim.bo[buffer].filetype = "darkmatter_map"
  local window = vim.api.nvim_open_win(
    buffer,
    true,
    vim.tbl_extend("force", area(), { style = "minimal", border = "rounded", title = " Code Map ", zindex = 45 })
  )
  vim.wo[window][0].wrap = false
  vim.wo[window][0].winhighlight = "NormalFloat:Normal"
  state = {
    root = root,
    window = window,
    origin = origin,
    history = {},
    view = relative and { kind = "file", path = relative } or { kind = "area", path = "" },
  }
  local keys = {
    ["<Esc>"] = M.close,
    q = M.close,
    ["<BS>"] = M.back,
    ["<CR>"] = press,
    ["<Tab>"] = step(1),
    ["<S-Tab>"] = step(-1),
    ["/"] = M.find,
    ["<C-p>"] = M.find,
    o = function()
      if state.view.kind == "file" then
        M.open_file()
      end
    end,
    ["<LeftMouse>"] = click,
    ["<2-LeftMouse>"] = click,
  }
  for key, action in pairs(keys) do
    vim.keymap.set("n", key, function()
      action()
    end, { buffer = buffer, nowait = true })
  end
  render()
  refresh(root)
end

function M.open_current()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or path == "" then
    return M.open()
  end
  M.open(path)
end

local function colors()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local normal, accent, muted, bar = get("Normal"), get("Function"), get("Comment"), get("StatusLine")
  local page = normal.bg or (vim.o.background == "light" and 0xffffff or 0x1a1b26)
  local lift = require("darkmatter.readable").lift
  local quiet = muted.fg and lift(muted.fg, page)
  local groups = {
    Title = { fg = normal.fg, bold = true },
    Heading = { fg = accent.fg, bold = true },
    File = { fg = normal.fg, underline = false },
    Name = { fg = get("Type").fg and lift(get("Type").fg, page) },
    Quiet = { fg = quiet },
    More = { fg = accent.fg },
    Line = { fg = quiet },
    Box = { fg = accent.fg },
    Bar = { fg = accent.fg },
    Button = { fg = normal.fg, bg = bar.bg },
  }
  for name, highlight in pairs(groups) do
    vim.api.nvim_set_hl(0, "DarkmatterMap" .. name, highlight)
  end
end

function M.setup()
  colors()
  local group = vim.api.nvim_create_augroup("darkmatter_map", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      if is_open() then
        vim.api.nvim_win_set_config(state.window, area())
        render()
      end
    end,
  })
end

return M
