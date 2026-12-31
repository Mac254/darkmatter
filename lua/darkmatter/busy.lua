local M = {}

local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local still = "…"
local show_after = 250
local count_after = 5000
local forget_after = 120000
local ready_for = 2500

local names = {
  vtsls = "TypeScript",
  ts_ls = "TypeScript",
  vue_ls = "Vue",
  svelte = "Svelte",
  astro = "Astro",
  tailwindcss = "Tailwind",
  eslint = "ESLint",
  oxlint = "Oxlint",
  ["rust-analyzer"] = "Rust",
  rust_analyzer = "Rust",
  gopls = "Go",
  jdtls = "Java",
  kotlin_language_server = "Kotlin",
  omnisharp = "C#",
  ruby_lsp = "Ruby",
  pyright = "Python",
  basedpyright = "Python",
  clangd = "C and C++",
  lua_ls = "Lua",
  marksman = "Markdown",
}

local jobs = {}
local waits = {}
local progress = {}
local finished = {}
local first_seen = {}
local number = 0
local ticker
local blocking
local tools_since
local tools_started = false
local ready_until = 0

local function now()
  return vim.uv.now()
end

local function moves()
  return require("darkmatter.motion").level().id ~= "off"
end

function M.icon()
  return moves() and frames[math.floor(now() / 100) % #frames + 1] or still
end

function M.elapsed(milliseconds)
  local seconds = math.floor(milliseconds / 1000)
  if milliseconds < count_after then
    return ""
  end
  if seconds < 60 then
    return ("  %d s"):format(seconds)
  end
  return ("  %d min %d s"):format(math.floor(seconds / 60), seconds % 60)
end

local function redraw_status()
  if package.loaded.lualine then
    require("lualine").refresh({ scope = "window", place = { "statusline" } })
  end
end

local function draw(job)
  local age = now() - job.began
  if age < show_after then
    return
  end
  local icon, message = M.icon(), job.text .. M.elapsed(age)
  if job.icon == icon and job.message == message then
    return
  end
  job.icon, job.message = icon, message
  Snacks.notifier.notify(message, vim.log.levels.INFO, {
    id = job.id,
    icon = icon,
    timeout = false,
    history = false,
  })
end

local function is_starting(client)
  first_seen[client.id] = first_seen[client.id] or now()
  return not client.initialized and not client:is_stopped() and now() - first_seen[client.id] < forget_after
end

local function working()
  local found = {}
  for id, tokens in pairs(progress) do
    if not vim.lsp.get_client_by_id(id) then
      progress[id] = nil
    else
      for token, step in pairs(tokens) do
        if now() - step.at > forget_after then
          tokens[token] = nil
        else
          found[id] = math.max(found[id] or -1, step.percentage or -1)
        end
      end
    end
  end
  return found
end

local function name_of(id)
  local client = vim.lsp.get_client_by_id(id)
  return client and (names[client.name] or client.name) or "Language tool"
end

function M.describe(starting, active)
  if #starting > 0 then
    return #starting == 1 and "Starting " .. starting[1] or ("Starting %d language tools"):format(#starting)
  end
  if #active == 0 then
    return nil
  end
  if #active > 1 then
    return ("%d language tools are working"):format(#active)
  end
  local percentage = active[1].percentage
  return active[1].name .. " is working" .. (percentage >= 0 and (" %d%%"):format(percentage) or "")
end

local function tools()
  local starting, active = {}, {}
  for _, client in ipairs(vim.lsp.get_clients({ _uninitialized = true })) do
    if is_starting(client) then
      starting[#starting + 1] = names[client.name] or client.name
    end
  end
  for id, percentage in pairs(working()) do
    active[#active + 1] = { name = name_of(id), percentage = percentage }
  end
  return M.describe(starting, active), #starting > 0
end

local tools_text

local function watch_tools()
  local text, starting = tools()
  tools_text = text
  if text then
    tools_since = tools_since or now()
    tools_started = tools_started or starting
    ready_until = 0
  elseif tools_since then
    if tools_started and now() - tools_since > 1000 then
      ready_until = now() + ready_for
    end
    tools_since, tools_started = nil, false
  end
  return text ~= nil or ready_until > now()
end

function M.status()
  local text = ""
  if blocking then
    text = still .. " " .. blocking
  elseif tools_text and tools_since and now() - tools_since >= show_after then
    text = M.icon() .. " " .. tools_text
  elseif ready_until > now() then
    text = "✓ Language tools are ready"
  end
  return (text:gsub("%%", "%%%%"))
end

local function stop()
  if ticker then
    ticker:stop()
    ticker:close()
    ticker = nil
  end
end

local function tick()
  if not ticker then
    return
  end
  for _, job in pairs(jobs) do
    draw(job)
  end
  local had_waits = next(waits) ~= nil
  for key, wait in pairs(waits) do
    if now() - wait.began > wait.limit or not wait.busy() then
      waits[key] = nil
    end
  end
  if had_waits then
    vim.cmd("redrawstatus!")
  end
  local watching = watch_tools()
  redraw_status()
  if not watching and next(jobs) == nil and next(waits) == nil then
    stop()
  end
end

local function run()
  if ticker or #vim.api.nvim_list_uis() == 0 then
    return
  end
  ticker = vim.uv.new_timer()
  ticker:start(0, moves() and 100 or 500, vim.schedule_wrap(tick))
end

function M.is_running()
  return ticker ~= nil
end

function M.start(text)
  number = number + 1
  local job = { id = "darkmatter_busy_" .. number, text = text, began = now() }
  jobs[job.id] = job

  function job.say(next_text)
    job.text = next_text
  end

  function job.done(message, level)
    if not jobs[job.id] then
      return
    end
    jobs[job.id] = nil
    if not job.message then
      return message and vim.notify(message, level)
    end
    if message then
      Snacks.notifier.notify(message, level or vim.log.levels.INFO, { id = job.id })
    else
      Snacks.notifier.hide(job.id)
    end
  end

  run()
  return job
end

function M.wait(key, limit, busy)
  waits[key] = { began = now(), limit = limit, busy = busy }
  run()
end

function M.is_waiting(key)
  return waits[key] ~= nil
end

function M.is_learning(buffer)
  return vim.iter(vim.lsp.get_clients({ bufnr = buffer, _uninitialized = true })):any(function(client)
    return is_starting(client) or not finished[client.id] and next(progress[client.id] or {}) ~= nil
  end)
end

function M.block(text)
  blocking = text
  if #vim.api.nvim_list_uis() == 0 or not package.loaded.lualine then
    return
  end
  require("lualine").refresh({ scope = "window", place = { "statusline" }, force = true })
  if text then
    vim.cmd.redraw()
  end
end

function M.on_progress(id, token, value)
  if type(value) ~= "table" then
    return
  end
  local tokens = progress[id] or {}
  progress[id] = tokens
  if value.kind == "end" then
    tokens[token] = nil
    finished[id] = finished[id] or next(tokens) == nil
    return
  end
  local step = tokens[token] or {}
  tokens[token] = { at = now(), percentage = value.percentage or step.percentage }
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_busy", { clear = true })
  vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = function(event)
      local params = event.data.params
      M.on_progress(event.data.client_id, params.token, params.value)
      run()
    end,
  })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(event)
      if vim.bo[event.buf].buftype == "" then
        vim.defer_fn(run, 50)
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufWritePre", {
    group = group,
    callback = function(event)
      local slow = vim.tbl_contains(require("darkmatter.tools").slow_to_start, vim.bo[event.buf].filetype)
      if slow and LazyVim.format.enabled(event.buf) and #require("conform").list_formatters_to_run(event.buf) > 0 then
        M.block("Tidying the file")
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function()
      if blocking then
        M.block(nil)
      end
    end,
  })
end

return M
