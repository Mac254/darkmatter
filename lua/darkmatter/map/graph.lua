local M = {}

local many = 12
local measured = 300
local common = { index = true, main = true, mod = true, init = true, types = true, style = true, styles = true }

local function name_of(path)
  return path:match("[^/]*$")
end

local function folder_of(path)
  return path:match("^(.*)/[^/]*$") or ""
end

function M.is_test(path)
  local name = name_of(path)
  return name:find("[._]test%.") ~= nil
    or name:find("[._]spec%.") ~= nil
    or name:find("^test_") ~= nil
    or name:find("Test%.php$") ~= nil
    or path:find("^tests?/") ~= nil
    or path:find("/tests?/") ~= nil
    or path:find("/__tests__/") ~= nil
    or path:find("^e2e/") ~= nil
    or path:find("/e2e/") ~= nil
end

function M.is_setup(path)
  local name = name_of(path)
  return name:find("%.config%.") ~= nil or name:find("^%.") ~= nil or name:find("%.d%.ts$") ~= nil
end

local function stem(path)
  local name = name_of(path):gsub("^test_", "")
  return (name:match("^([^.]+)") or name):gsub("Test$", ""):gsub("_test$", ""):lower()
end

function M.short_names(files)
  local endings, seen = {}, {}
  for index, path in ipairs(files) do
    local parts = vim.split(path, "/", { plain = true })
    endings[index] = {}
    for first = #parts, 1, -1 do
      local ending = table.concat(parts, "/", first)
      table.insert(endings[index], ending)
      seen[ending] = (seen[ending] or 0) + 1
    end
  end
  return vim.tbl_map(function(options)
    return vim.iter(options):find(function(ending)
      return seen[ending] == 1
    end) or options[#options]
  end, endings)
end

function M.build(data)
  local graph = { files = data.files, uses = {}, used_by = {}, position = {}, stems = {}, together = {}, labels = {} }
  graph.missed = data.missed or 0
  graph.links = #data.edges
  for index, path in ipairs(data.files) do
    graph.position[path] = index
    graph.uses[index], graph.used_by[index], graph.together[index] = {}, {}, {}
    local key = stem(path)
    graph.stems[key] = graph.stems[key] or {}
    table.insert(graph.stems[key], index)
  end
  graph.labels = M.short_names(data.files)
  for _, edge in ipairs(data.edges) do
    graph.uses[edge.from][edge.to] = edge
    graph.used_by[edge.to][edge.from] = edge
  end
  for _, pair in ipairs(data.together or {}) do
    graph.together[pair[1]][pair[2]] = pair[3]
    graph.together[pair[2]][pair[1]] = pair[3]
  end
  return graph
end

function M.count(links)
  return vim.tbl_count(links)
end

function M.neighbours(graph, index, direction)
  local result = {}
  for other, edge in pairs(graph[direction][index]) do
    result[#result + 1] =
      { file = other, names = edge.names, weight = M.count(graph.used_by[other]), test = M.is_test(graph.files[other]) }
  end
  table.sort(result, function(a, b)
    if a.test ~= b.test then
      return b.test
    end
    if a.weight ~= b.weight then
      return a.weight > b.weight
    end
    return graph.files[a.file] < graph.files[b.file]
  end)
  return result
end

local function shared(graph, index, first, second, score)
  local counts, weights = {}, {}
  for middle in pairs(graph[first][index]) do
    local reach = M.count(graph[second][middle])
    if reach <= 60 then
      for other in pairs(graph[second][middle]) do
        if other ~= index then
          counts[other] = (counts[other] or 0) + 1
          weights[other] = (weights[other] or 0) + 1 / math.log(2 + reach)
        end
      end
    end
  end
  local own = M.count(graph[first][index])
  for other, count in pairs(counts) do
    if count > 1 then
      score(other, 2 * weights[other] / math.sqrt(own * M.count(graph[first][other])), count)
    end
  end
end

function M.related(graph, index)
  local found = {}
  local function add(other, points, reason)
    if other == index or graph.uses[index][other] or graph.used_by[index][other] then
      return
    end
    found[other] = found[other] or { file = other, score = 0, reasons = {} }
    found[other].score = found[other].score + points
    table.insert(found[other].reasons, { points = points, text = reason })
  end

  local path = graph.files[index]
  local own_stem = stem(path)
  if not common[own_stem] and #graph.stems[own_stem] <= many then
    for _, other in ipairs(graph.stems[own_stem]) do
      local other_path = graph.files[other]
      if M.is_test(other_path) and not M.is_test(path) then
        add(other, 3, "tests this file")
      elseif M.is_test(path) and not M.is_test(other_path) then
        add(other, 3, "is tested here")
      else
        add(other, folder_of(other_path) == folder_of(path) and 2.5 or 1.5, "has the same name")
      end
    end
  end
  for other, count in pairs(graph.together[index]) do
    add(other, math.min(count, 10) / 4, "changed together " .. count .. " times")
  end
  shared(graph, index, "used_by", "uses", function(other, points, count)
    add(other, points, "used by the same " .. count .. " files")
  end)
  shared(graph, index, "uses", "used_by", function(other, points, count)
    add(other, points, "uses the same " .. count .. " files")
  end)

  local result = vim.tbl_values(found)
  for _, match in ipairs(result) do
    table.sort(match.reasons, function(a, b)
      return a.points > b.points
    end)
  end
  table.sort(result, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end
    return a.file < b.file
  end)
  return result
end

local function within(path, folder)
  return folder == "" or vim.startswith(path, folder .. "/")
end

function M.inside(graph, folder)
  local result = {}
  for index, path in ipairs(graph.files) do
    if within(path, folder) then
      result[#result + 1] = index
    end
  end
  return result
end

local function split(graph, folder, members)
  local groups = {}
  for _, index in ipairs(members) do
    local rest = folder == "" and graph.files[index] or graph.files[index]:sub(#folder + 2)
    local first = rest:match("^([^/]+)/")
    local path = first and (folder == "" and first or folder .. "/" .. first) or folder
    groups[path] = groups[path] or {}
    table.insert(groups[path], index)
  end
  return groups
end

function M.areas(graph, folder)
  local members = M.inside(graph, folder)
  local groups = split(graph, folder, members)
  local closed = { [folder] = true }
  while true do
    local largest
    for path, files in pairs(groups) do
      if
        not closed[path] and (not largest or #files > #groups[largest] or #files == #groups[largest] and path < largest)
      then
        largest = path
      end
    end
    if not largest or #groups[largest] < math.max(4, #members * 0.2) then
      break
    end
    local parts = split(graph, largest, groups[largest])
    local size = vim.tbl_count(parts)
    if vim.tbl_count(groups) - 1 + size > many then
      closed[largest] = true
    else
      groups[largest] = nil
      for path, files in pairs(parts) do
        groups[path] = files
      end
      closed[largest] = true
    end
  end

  local area_of, areas = {}, {}
  for path, files in pairs(groups) do
    local area = { path = path, count = #files, files = files, uses = {}, loose = path == folder or nil }
    areas[#areas + 1] = area
    for _, index in ipairs(files) do
      area_of[index] = area
    end
  end
  for _, index in ipairs(members) do
    for other in pairs(graph.uses[index]) do
      local from, to = area_of[index], area_of[other]
      if to and to ~= from then
        from.uses[to.path] = (from.uses[to.path] or 0) + 1
      end
    end
  end
  table.sort(areas, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.path < b.path
  end)
  return areas
end

function M.most_used(graph, folder, limit)
  local result = {}
  for _, index in ipairs(M.inside(graph, folder)) do
    local count = M.count(graph.used_by[index])
    if count > 1 then
      result[#result + 1] = { file = index, count = count }
    end
  end
  table.sort(result, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.file < b.file
  end)
  return vim.list_slice(result, 1, limit)
end

function M.reach(graph, index)
  local seen, queue, total = { [index] = true }, { index }, 0
  while #queue > 0 do
    for other in pairs(graph.uses[table.remove(queue)]) do
      if not seen[other] then
        seen[other] = true
        total = total + 1
        queue[#queue + 1] = other
      end
    end
  end
  return total
end

function M.starting_points(graph, folder, limit)
  local result = {}
  for _, index in ipairs(M.inside(graph, folder)) do
    local path = graph.files[index]
    local first = next(graph.uses[index]) and not next(graph.used_by[index])
    if first and not M.is_test(path) and not M.is_setup(path) then
      result[#result + 1] = { file = index, count = M.count(graph.uses[index]) }
    end
  end
  table.sort(result, function(a, b)
    return a.count == b.count and a.file < b.file or a.count > b.count
  end)
  result = vim.list_slice(result, 1, measured)
  for _, item in ipairs(result) do
    item.count = M.reach(graph, item.file)
  end
  table.sort(result, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.file < b.file
  end)
  return vim.list_slice(result, 1, limit)
end

function M.circles(graph, folder)
  local order, low, on_stack, stack, counter, circles = {}, {}, {}, {}, 0, {}
  local function needed(index)
    local result = {}
    for other, edge in pairs(graph.uses[index]) do
      if not edge.only_types then
        result[#result + 1] = other
      end
    end
    return result
  end
  for _, start in ipairs(M.inside(graph, folder)) do
    local work = order[start] and {} or { { file = start } }
    while #work > 0 do
      local step = work[#work]
      local index = step.file
      if not step.next then
        counter = counter + 1
        order[index], low[index], on_stack[index] = counter, counter, true
        stack[#stack + 1] = index
        step.targets, step.next = needed(index), 1
      end
      local target = step.targets[step.next]
      if target then
        step.next = step.next + 1
        if not order[target] then
          work[#work + 1] = { file = target }
        elseif on_stack[target] then
          low[index] = math.min(low[index], order[target])
        end
      else
        work[#work] = nil
        local parent = work[#work]
        if parent then
          low[parent.file] = math.min(low[parent.file], low[index])
        end
        if low[index] == order[index] then
          local circle, member = {}, nil
          repeat
            member = table.remove(stack)
            on_stack[member] = false
            circle[#circle + 1] = member
          until member == index
          if #circle > 1 then
            table.sort(circle)
            circles[#circles + 1] = circle
          end
        end
      end
    end
  end
  table.sort(circles, function(a, b)
    return #a == #b and a[1] < b[1] or #a < #b
  end)
  return circles
end

return M
