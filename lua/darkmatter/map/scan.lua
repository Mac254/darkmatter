local M = {}

local largest = 400 * 1024
local commits_read = 500
local commit_limit = 25

local script = { "ts", "tsx", "js", "jsx", "mjs", "cjs", "mts", "cts", "vue", "svelte", "astro" }
local style = { "css", "scss", "sass", "less" }
local kinds =
  { html = "html", py = "python", php = "php", lua = "lua", c = "c", h = "c", cc = "c", cpp = "c", hpp = "c" }
for _, extension in ipairs(script) do
  kinds[extension] = "script"
end
for _, extension in ipairs(style) do
  kinds[extension] = "style"
end

local script_endings = { "", ".ts", ".tsx", ".js", ".jsx", ".vue", ".svelte", ".astro", ".mjs", ".mts", ".d.ts" }
for _, extension in ipairs({ "ts", "tsx", "js", "jsx", "vue", "svelte", "mjs" }) do
  script_endings[#script_endings + 1] = "/index." .. extension
end
local style_endings = { "", ".scss", ".css", ".sass", ".less", "/_index.scss", "/index.scss" }

function M.kind(path)
  return kinds[path:match("%.([%w]+)$") or ""]
end

local function read(path)
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.size > largest then
    return nil
  end
  local file = io.open(path, "rb")
  if not file then
    return nil
  end
  local text = file:read("*a")
  file:close()
  return text
end

function M.decode(text)
  local kept = {}
  local index = 1
  while index <= #text do
    local two = text:sub(index, index + 1)
    if text:sub(index, index) == '"' then
      local last = index + 1
      while last <= #text and text:sub(last, last) ~= '"' do
        last = last + (text:sub(last, last) == "\\" and 2 or 1)
      end
      kept[#kept + 1] = text:sub(index, last)
      index = last + 1
    elseif two == "//" then
      index = text:find("\n", index, true) or #text + 1
    elseif two == "/*" then
      local _, last = text:find("*/", index + 2, true)
      index = (last or #text) + 1
    else
      kept[#kept + 1] = text:sub(index, index)
      index = index + 1
    end
  end
  local clean = table.concat(kept):gsub(",%s*([}%]])", "%1")
  local ok, value = pcall(vim.json.decode, clean, { luanil = { object = true, array = true } })
  return ok and type(value) == "table" and value or nil
end

local function normal(path)
  local parts = {}
  for part in path:gmatch("[^/]+") do
    if part == ".." then
      if #parts == 0 then
        return nil
      end
      parts[#parts] = nil
    elseif part ~= "." then
      parts[#parts + 1] = part
    end
  end
  return table.concat(parts, "/")
end

local function folder_of(path)
  return path:match("^(.*)/[^/]*$") or ""
end

local function join(folder, path)
  return normal(folder .. "/" .. path)
end

local function clause_names(clause)
  local names = {}
  local braces = clause:match("{(.-)}")
  local outside = clause:gsub("{.-}", ""):gsub("^%s*type%s+", "")
  for name in outside:gmatch("[%w_$*]+[^,]*") do
    names[#names + 1] = name:match("^%*%s+as%s+([%w_$]+)") or name:match("^([%w_$]+)")
  end
  for part in (braces or ""):gmatch("[^,]+") do
    local name = part:gsub("^%s*type%s+", ""):match("([%w_$]+)")
    if name and name ~= "default" then
      names[#names + 1] = name
    elseif name then
      names[#names + 1] = part:match("as%s+([%w_$]+)")
    end
  end
  return names
end

local readers = {}

function readers.script(text)
  local found = {}
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line:find("^%s*//") and "" or line
  end
  text = "\n" .. table.concat(lines, "\n"):gsub("\n%s*/%*.-%*/", "\n")
  local from = 1
  while true do
    local first, last, word, clause, _, spec =
      text:find("\n%s*([ie][mx]port)%s+([^;\"'`()=]-)%s*from%s*([\"'])([^\"'\n]+)%3", from)
    if not first then
      break
    end
    found[#found + 1] = {
      spec = spec,
      names = clause_names(clause),
      only_types = clause:find("^type%s") ~= nil,
      passes_on = word == "export" or nil,
    }
    from = last
  end
  for _, pattern in ipairs({
    "\n%s*import%s*[\"']([^\"'\n]+)[\"']",
    "[^%w_.]import%s*%(%s*[\"']([^\"'\n]+)[\"']",
    "[^%w_.]require%s*%(%s*[\"']([^\"'\n]+)[\"']",
  }) do
    for spec in text:gmatch(pattern) do
      found[#found + 1] = { spec = spec, names = {} }
    end
  end
  for body in text:gmatch("<style.->(.-)</style>") do
    vim.list_extend(found, readers.style(body))
  end
  return found
end

function readers.style(text)
  local found = {}
  for _, rule in ipairs({ "import", "use", "forward", "reference" }) do
    for spec in text:gmatch("@" .. rule .. "%s+[^;\"'\n]*[\"']([^\"'\n]+)[\"']") do
      found[#found + 1] = { spec = spec, names = {} }
    end
  end
  return found
end

function readers.html(text)
  local found = {}
  for spec in text:gmatch("<script[^>]-src%s*=%s*[\"']([^\"']+)[\"']") do
    found[#found + 1] = { spec = spec, names = {} }
  end
  return found
end

function readers.lua(text)
  local found = {}
  for spec in text:gmatch("require%s*%(?%s*[\"']([%w_.%-/]+)[\"']") do
    found[#found + 1] = { spec = spec, names = {} }
  end
  return found
end

function readers.c(text)
  local found = {}
  for spec in text:gmatch('#%s*include%s*"([^"\n]+)"') do
    found[#found + 1] = { spec = spec, names = {} }
  end
  return found
end

function readers.php(text)
  local found = {}
  for spec in text:gmatch("\n%s*use%s+([%w_\\]+)") do
    found[#found + 1] = { spec = spec, names = { spec:match("([%w_]+)$") } }
  end
  return found
end

function readers.python(text)
  local found = {}
  text = "\n" .. text:gsub("\\\n", " ")
  for spec, rest in text:gmatch("\n[ \t]*from[ \t]+([%w_.]+)[ \t]+import[ \t]+([^\n]*)") do
    local first = text:find("from " .. spec, 1, true)
    if rest:find("^%(") and first then
      rest = text:match("^.-%((.-)%)", first) or rest
    end
    local names = {}
    for part in rest:gsub("#[^\n]*", ""):gsub("[()]", ""):gmatch("[^,]+") do
      names[#names + 1] = part:match("([%w_]+)")
    end
    found[#found + 1] = { spec = spec, names = names, members = true }
  end
  for specs in text:gmatch("\n[ \t]*import[ \t]+([%w_., \t]+)") do
    for spec in specs:gmatch("[^,]+") do
      found[#found + 1] = { spec = spec:match("([%w_.]+)"), names = {} }
    end
  end
  return found
end

function M.imports(kind, text)
  return readers[kind](text)
end

function M.resolver(root, known)
  local configs, packages, composer = {}, {}, {}
  local resolve = {}

  local function json(path)
    local text = read(root .. "/" .. path)
    return text and M.decode(text)
  end

  for path in pairs(known) do
    local name = path:match("[^/]*$")
    if name == "package.json" then
      local package = json(path)
      if package and package.name then
        packages[package.name] = { folder = folder_of(path), exports = package.exports }
      end
    elseif name == "composer.json" then
      local loads = (json(path) or {}).autoload or {}
      for prefix, folder in pairs(loads["psr-4"] or {}) do
        composer[#composer + 1] =
          { prefix = prefix, folder = join(folder_of(path), type(folder) == "table" and folder[1] or folder) }
      end
    end
  end

  local function try(base, endings)
    if not base then
      return nil
    end
    for _, ending in ipairs(endings) do
      if known[base .. ending] then
        return base .. ending
      end
    end
    local bare = base:match("^(.*)%.[mc]?jsx?$")
    if bare then
      for _, ending in ipairs({ ".ts", ".tsx", ".mts" }) do
        if known[bare .. ending] then
          return bare .. ending
        end
      end
    end
    local folder, name = base:match("^(.*/)([^/]+)$")
    return folder
        and endings == style_endings
        and known[folder .. "_" .. name .. ".scss"]
        and folder .. "_" .. name .. ".scss"
      or nil
  end

  local function load_config(path, depth)
    local config = known[path] and json(path)
    if not config or depth > 4 then
      return {}
    end
    local options = config.compilerOptions or {}
    local rules = {}
    local base = join(folder_of(path), options.baseUrl or ".")
    for pattern, targets in pairs(options.paths or {}) do
      if type(targets) == "table" then
        rules[#rules + 1] = { pattern = pattern, targets = targets, base = base }
      end
    end
    if options.baseUrl then
      rules[#rules + 1] = { pattern = "*", targets = { "*" }, base = base }
    end
    if options.paths == nil then
      local parents = type(config.extends) == "table" and config.extends or { config.extends }
      for _, parent in ipairs(parents) do
        if parent:find("^%.") then
          local target = join(folder_of(path), parent)
          vim.list_extend(rules, load_config(known[target] and target or (target or "") .. ".json", depth + 1))
        end
      end
    end
    return rules
  end

  local function rules_for(folder)
    if configs[folder] then
      return configs[folder]
    end
    local rules = {}
    for _, name in ipairs({ "tsconfig.app.json", "tsconfig.json", "jsconfig.json" }) do
      vim.list_extend(rules, load_config(folder == "" and name or folder .. "/" .. name, 0))
    end
    if folder ~= "" then
      vim.list_extend(rules, rules_for(folder_of(folder)))
    end
    configs[folder] = rules
    return rules
  end

  local function by_rules(folder, spec, endings)
    for _, rule in ipairs(rules_for(folder)) do
      local before, after = rule.pattern:match("^(.-)%*(.*)$")
      local rest = rule.pattern == spec and "" or nil
      if before and vim.startswith(spec, before) and (after == "" or vim.endswith(spec, after)) then
        rest = spec:sub(#before + 1, #spec - #after)
      end
      if rest then
        for _, target in ipairs(rule.targets) do
          local path = join(rule.base, (target:gsub("%*", (rest:gsub("%%", "%%%%")))))
          local found = try(path, endings)
          if found then
            return found
          end
        end
      end
    end
  end

  local function by_package(spec, endings)
    local name = spec:match("^@[^/]+/[^/]+") or spec:match("^[^/]+")
    local package = packages[name]
    if not package then
      return nil
    end
    local rest = spec:sub(#name + 1)
    if type(package.exports) == "table" then
      for pattern, target in pairs(package.exports) do
        target = type(target) == "table" and (target.import or target.default or target.types) or target
        local before = pattern:sub(2):match("^(.-)%*")
        if type(target) == "string" then
          if pattern:sub(2) == rest then
            return try(join(package.folder, target), endings)
          elseif before and rest ~= "" and vim.startswith(rest, before) then
            local filled = target:gsub("%*", (rest:sub(#before + 1):gsub("%%", "%%%%")))
            local found = try(join(package.folder, filled), endings)
            if found then
              return found
            end
          end
        end
      end
    end
    return try(join(package.folder, "src" .. rest), endings) or try(join(package.folder, "." .. rest), endings)
  end

  local function by_habit(folder, spec, endings)
    local rest = spec:match("^[@~]/(.+)$")
    local library = spec:match("^%$lib/?(.*)$")
    if not rest and not library then
      return nil
    end
    while true do
      if known[folder == "" and "package.json" or folder .. "/package.json"] or folder == "" then
        if library then
          return try(join(folder, "src/lib/" .. library), endings)
        end
        return try(join(folder, "src/" .. rest), endings)
          or try(join(folder, "app/" .. rest), endings)
          or try(join(folder, "resources/js/" .. rest), endings)
          or try(join(folder, rest), endings)
      end
      folder = folder_of(folder)
    end
  end

  function resolve.script(from, item, endings)
    endings = endings or script_endings
    local spec = item.spec:gsub("[?].*$", "")
    local folder = folder_of(from)
    if spec:find("^%.") then
      return try(join(folder, spec), endings) or try(join(folder, spec), style_endings), true
    end
    if spec:find("^/") then
      return try(join(folder, "." .. spec), endings) or try(normal(spec), endings), false
    end
    local found = by_rules(folder, spec, endings) or by_package(spec, endings) or by_habit(folder, spec, endings)
    return found, spec:find("^[@~]/") ~= nil
  end

  function resolve.style(from, item)
    if item.spec:find("^https?:") then
      return nil
    end
    local near = try(join(folder_of(from), item.spec), style_endings)
    if near then
      return near
    end
    return resolve.script(from, { spec = item.spec }, style_endings)
  end

  resolve.html = resolve.script

  function resolve.c(from, item)
    for _, folder in ipairs({ folder_of(from), "include", "src", "" }) do
      local path = join(folder, item.spec)
      if path and known[path] then
        return path
      end
    end
  end

  function resolve.lua(_, item)
    local path = item.spec:gsub("%.", "/")
    for _, before in ipairs({ "lua/", "", "src/" }) do
      for _, after in ipairs({ ".lua", "/init.lua" }) do
        if known[before .. path .. after] then
          return before .. path .. after
        end
      end
    end
  end

  function resolve.php(_, item)
    for _, rule in ipairs(composer) do
      if vim.startswith(item.spec, rule.prefix) then
        local path = join(rule.folder, (item.spec:sub(#rule.prefix + 1):gsub("\\", "/"))) .. ".php"
        if known[path] then
          return path
        end
      end
    end
  end

  function resolve.python(from, item)
    local dots, name = item.spec:match("^(%.*)(.*)$")
    local folder = folder_of(from)
    local starts = {}
    if #dots > 0 then
      for _ = 2, #dots do
        folder = folder_of(folder)
      end
      starts[1] = folder
    else
      while true do
        starts[#starts + 1] = folder
        if folder == "" then
          break
        end
        folder = folder_of(folder)
      end
      starts[#starts + 1] = "src"
    end
    local path = name:gsub("%.", "/")
    for _, start in ipairs(starts) do
      local base = join(start, path)
      if base and item.members then
        for _, member in ipairs(item.names) do
          local inner = (base == "" and "" or base .. "/") .. member .. ".py"
          if known[inner] and inner ~= from then
            return inner
          end
        end
      end
      for _, ending in ipairs({ ".py", "/__init__.py" }) do
        if base and base ~= "" and known[base .. ending] and base .. ending ~= from then
          return base .. ending
        end
      end
    end
    return nil, #dots > 0
  end

  return resolve
end

local function pascal(tag)
  return (("-" .. tag):gsub("%-(%w)", string.upper))
end

function M.automatic(root, known, resolve)
  local scopes, by_name = {}, {}
  for path in pairs(known) do
    local name = path:match("([^/]+)%.vue$")
    if name and name:find("^%u") then
      by_name[name] = by_name[name] or {}
      table.insert(by_name[name], path)
    end
    if path:find("components%.d%.ts$") or path:find("auto%-imports%.d%.ts$") then
      local scope = folder_of(path):gsub("/?src$", "")
      scopes[scope] = scopes[scope] or {}
      for word, spec in (read(root .. "/" .. path) or ""):gmatch("([%w_$]+): typeof import%([\"'](.-)[\"']%)") do
        scopes[scope][word] = resolve.script(path, { spec = spec })
      end
    end
  end

  local function nearest(path, name)
    local best, best_shared
    for _, candidate in ipairs(by_name[name] or {}) do
      local shared = 0
      while shared < #path and path:sub(shared + 1, shared + 1) == candidate:sub(shared + 1, shared + 1) do
        shared = shared + 1
      end
      if not best or shared > best_shared or shared == best_shared and candidate < best then
        best, best_shared = candidate, shared
      end
    end
    return best
  end

  return function(path, text, imported)
    local words
    local folder = folder_of(path)
    while not words do
      words = scopes[folder]
      if folder == "" then
        break
      end
      folder = folder_of(folder)
    end
    local found = {}
    local function add(name, target)
      if target and not imported[name] and not found[name] then
        found[name] = target
      end
    end
    if path:find("%.vue$") then
      for tag in text:gmatch("<([%a][%w%-]*)") do
        if tag:find("^%u") or tag:find("-", 1, true) then
          local name = pascal(tag)
          add(name, words and words[name] or nearest(path, name))
        end
      end
    end
    if words and next(words) then
      for word in text:gmatch("[%a_$][%w_$]*") do
        if words[word] and not word:find("^%u") then
          add(word, words[word])
        end
      end
    end
    return found
  end
end

function M.pairs_from_log(output, position)
  local counts = {}
  for commit in (output .. "\1"):gmatch("(.-)\1") do
    local files = {}
    for path in commit:gmatch("[^\n]+") do
      files[#files + 1] = position[path]
    end
    if #files > 1 and #files <= commit_limit then
      table.sort(files)
      for a = 1, #files do
        for b = a + 1, #files do
          local key = files[a] .. ":" .. files[b]
          counts[key] = (counts[key] or 0) + 1
        end
      end
    end
  end
  local result = {}
  for key, count in pairs(counts) do
    if count > 1 then
      local a, b = key:match("^(%d+):(%d+)$")
      result[#result + 1] = { tonumber(a), tonumber(b), count }
    end
  end
  return result
end

local installed = { "node_modules", ".venv", "venv", "__pycache__" }
local generated = { "dist", "build", "coverage", "vendor", "target", ".next", ".nuxt", ".output", ".svelte-kit" }

function M.scan(root)
  local command = { "rg", "--files", "--hidden", "--no-require-git" }
  local skipped = vim.list_extend({ ".git" }, installed)
  if not vim.fs.root(root, ".git") then
    vim.list_extend(skipped, generated)
  end
  for _, name in ipairs(skipped) do
    vim.list_extend(command, { "--glob", "!**/" .. name })
  end
  command[#command + 1] = "."
  local listed = vim.system(command, { cwd = root, text = true }):wait()
  local known, files, position = {}, {}, {}
  for path in (listed.stdout or ""):gmatch("[^\n]+") do
    known[path:gsub("^%./", "")] = true
  end
  for path in pairs(known) do
    local written = path:find("%.min%.") or path:find("components%.d%.ts$") or path:find("auto%-imports%.d%.ts$")
    if M.kind(path) and not written then
      files[#files + 1] = path
    end
  end
  table.sort(files)
  for index, path in ipairs(files) do
    position[path] = index
  end

  local resolve = M.resolver(root, known)
  local automatic = M.automatic(root, known, resolve)
  local edges, missed = {}, 0
  for index, path in ipairs(files) do
    local text = read(root .. "/" .. path)
    local kind = M.kind(path)
    local linked, imported = {}, {}
    local function link(to, names, only_types)
      local edge = linked[to]
      if not edge then
        edge = { from = index, to = to, names = {}, only_types = true }
        linked[to] = edge
        edges[#edges + 1] = edge
      end
      edge.only_types = edge.only_types and only_types == true
      for _, name in ipairs(names) do
        if not vim.tbl_contains(edge.names, name) then
          edge.names[#edge.names + 1] = name
        end
      end
    end
    for _, item in ipairs(text and readers[kind](text) or {}) do
      local target, expected = resolve[kind](path, item)
      local to = target and position[target]
      for _, name in ipairs(item.names) do
        imported[name] = true
      end
      if to and to ~= index then
        link(to, item.names, item.only_types)
      elseif not target and expected then
        missed = missed + 1
      end
    end
    if text and kind == "script" then
      for name, target in pairs(automatic(path, text, imported)) do
        if position[target] and position[target] ~= index then
          link(position[target], { name })
        end
      end
    end
  end

  local log = vim
    .system({
      "git",
      "-c",
      "core.quotepath=false",
      "log",
      "--no-merges",
      "--relative",
      "--name-only",
      "--format=%x01",
      "-n",
      tostring(commits_read),
    }, { cwd = root, text = true })
    :wait()
  local together = log.code == 0 and M.pairs_from_log(log.stdout, position) or {}
  return { files = files, edges = edges, together = together, missed = missed }
end

return M
