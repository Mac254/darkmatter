local M = {}

local web = { ts = 1, tsx = 1, js = 1, jsx = 1, mjs = 1, cjs = 1, vue = 1, svelte = 1, astro = 1 }
local skipped = { "md", "txt", "json", "jsonl", "lock", "svg", "map", "csv", "log", "min.js", "min.css" }
local most_lines = 600000
local rows_per_step = 4000

M.weights = { word = 0.6, member = 0.4, follows = 2, third = 2.5, loose = 0.2, scope = 3, import = -1, old = -8 }

local function empty()
  return { words = {}, members = {}, follows = {}, third = {}, lines = {} }
end

local index = empty()
local running = false
local waiting

local function command()
  local arguments = { "rg", "--no-heading", "--no-line-number", "--with-filename", "--max-filesize", "400K" }
  for _, extension in ipairs(skipped) do
    vim.list_extend(arguments, { "-g", "!*." .. extension })
  end
  vim.list_extend(arguments, { "-e", "[A-Za-z]{2}", "." })
  local script = vim.api.nvim_get_runtime_file("lua/darkmatter/usage/tokens.awk", false)[1]
  return ("%s | head -n %d | awk -f %s"):format(
    table.concat(vim.tbl_map(vim.fn.shellescape, arguments), " "),
    most_lines,
    vim.fn.shellescape(script)
  )
end

local kinds = { W = "words", M = "members", F = "follows", T = "third" }

local function read(output, done)
  local built = empty()
  local rows = output:gmatch("(%u)\t(%d+)\t([^\n]*)\n")
  local function step()
    for _ = 1, rows_per_step do
      local kind, count, key = rows()
      if not kind then
        return done(built)
      end
      if kind == "L" then
        local family, line = key:match("^([^\t]*)\t(.*)$")
        built.lines[family] = built.lines[family] or {}
        built.lines[family][line] = tonumber(count)
      else
        built[kinds[kind]][key] = tonumber(count)
      end
    end
    vim.defer_fn(step, 1)
  end
  step()
end

function M.refresh(folder)
  folder = folder or vim.fn.getcwd()
  if running then
    waiting = folder
    return
  end
  if vim.fn.executable("rg") == 0 or folder == vim.fn.expand("~") or folder == "/" then
    return
  end
  running = true
  vim.system(
    { "sh", "-c", command() },
    { cwd = folder, text = true, env = { LC_ALL = "C" }, timeout = 30000 },
    vim.schedule_wrap(function(result)
      read(result.stdout or "", function(built)
        index = built
        running = false
        if waiting then
          local next_folder = waiting
          waiting = nil
          M.refresh(next_folder)
        end
      end)
    end)
  )
end

function M.is_ready()
  return not running and next(index.words) ~= nil
end

function M.words(owner)
  if not owner then
    return index.words
  end
  local known = {}
  local prefix = owner .. "\t"
  for key, count in pairs(index.follows) do
    if vim.startswith(key, prefix) and index.members[key:sub(#prefix + 1)] then
      known[key:sub(#prefix + 1)] = count
    end
  end
  return next(known) and known or index.members
end

function M.lines(extension, prefix, limit)
  local found = {}
  for line, count in pairs(index.lines[web[extension] and "web" or extension] or {}) do
    if #line > #prefix and vim.startswith(line, prefix) then
      found[#found + 1] = { text = line, count = count }
    end
  end
  table.sort(found, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.text < b.text
  end)
  return vim.list_slice(found, 1, limit)
end

function M.owner(before)
  return before:match("([%w_$]+)[?!]?%.[%w_$]*$")
    or before:match("([%w_$]+)%->[%w_$]*$")
    or before:match("([%w_$]+)::[%w_$]*$")
end

local function tokens(text)
  local found = {}
  local from = 1
  while true do
    local start, stop = text:find("[%a_$][%w_$]*", from)
    if not start then
      return found
    end
    while true do
      local _, longer = text:find("^%-%w+", stop + 1)
      if not longer then
        break
      end
      stop = longer
    end
    found[#found + 1] = text:sub(start, stop)
    from = stop + 1
  end
end

local function bits(count)
  return math.log(1 + (count or 0), 2)
end

function M.rank(context, items)
  local weights = M.weights
  local before = context.line:sub(1, context.cursor[2])
  local typed = before:match("[%w_$%-]*$")
  local behind = tokens(before:sub(1, #before - #typed))
  local previous = behind[#behind]
  local pair = previous and behind[#behind - 1] and behind[#behind - 1] .. "\t" .. previous .. "\t"
  local owner = M.owner(before)
  typed = typed:lower()
  for _, item in ipairs(items) do
    local text = item.filterText or item.label
    local name = text:match("^%a%w*%-[%w%-]+$") or text:match("[%w_$]+")
    if name then
      local score = owner and weights.member * bits(index.members[name]) or weights.word * bits(index.words[name])
      if previous then
        score = score + weights.follows * bits(index.follows[previous .. "\t" .. name])
      end
      if pair then
        score = score + weights.third * bits(index.third[pair .. name])
      end
      local order = item.sortText or ""
      if not owner and order:find("^1[01]") then
        score = score + weights.scope
      elseif order:find("^16") then
        score = score + weights.import
      end
      if item.deprecated or vim.tbl_contains(item.tags or {}, 1) then
        score = score + weights.old
      end
      if not vim.startswith(name:lower(), typed) then
        score = score * weights.loose
      end
      item.score_offset = (item.score_offset or 0) + score
    end
  end
  return items
end

local function in_text()
  local ok, node = pcall(vim.treesitter.get_node, { ignore_injections = false })
  while ok and node do
    local kind = node:type()
    if kind:find("string") or kind:find("comment") or kind:find("attribute_value") then
      return not kind:find("substitution")
    end
    if kind:find("substitution") or kind:find("interpolation") then
      return false
    end
    node = node:parent()
  end
  return false
end

function M.allows_snippets(context)
  local before = context.line:sub(1, context.cursor[2])
  return M.owner(before) == nil and not in_text()
end

function M.setup()
  local timer = assert(vim.uv.new_timer())
  local function later(delay)
    timer:start(delay, 0, vim.schedule_wrap(M.refresh))
  end
  local group = vim.api.nvim_create_augroup("darkmatter_usage", { clear = true })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function()
      later(1500)
    end,
  })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      later(300)
    end,
  })
  later(300)
end

return M
