local M = {}

M.scripts = { "dev", "start", "serve", "preview" }
M.timeout = 90000

local servers = {}
local shown

local runners = {
  { "bun.lock", { "bun", "run" } },
  { "bun.lockb", { "bun", "run" } },
  { "pnpm-lock.yaml", { "pnpm", "run" } },
  { "yarn.lock", { "yarn", "run" } },
}

local local_hosts = { localhost = true, ["127.0.0.1"] = true, ["[::1]"] = true, ["0.0.0.0"] = true }

function M.url_from(text)
  text = text:gsub("\27%[[%d;?]*[%a]", "")
  for url in text:gmatch("https?://[%w%.%-%[%]:]+[^%s\"'<>]*") do
    local host = url:match("^https?://([^/:]+)") or url:match("^https?://(%[[^%]]+%])")
    if host and (local_hosts[host] or host:match("%.localhost$")) and url:match(":%d+") then
      url = url:gsub("^(https?://)0%.0%.0%.0", "%1localhost"):gsub("[%.,;)]+$", "")
      return url:match("/$") and url or (url:match("^https?://[^/]+$") and url .. "/" or url)
    end
  end
end

local function read_json(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local content = file:read("*a")
  file:close()
  local ok, decoded = pcall(vim.json.decode, content)
  return ok and type(decoded) == "table" and decoded or nil
end

function M.dev_command(root)
  local package = read_json(root .. "/package.json")
  local scripts = package and type(package.scripts) == "table" and package.scripts or {}
  for _, name in ipairs(M.scripts) do
    if type(scripts[name]) == "string" then
      local runner = { "npm", "run" }
      for _, lock in ipairs(runners) do
        if vim.uv.fs_stat(root .. "/" .. lock[1]) then
          runner = lock[2]
          break
        end
      end
      return vim.list_extend(vim.deepcopy(runner), { name }), name
    end
  end
end

function M.root(path)
  path = path ~= "" and path or vim.fn.getcwd()
  return vim.fs.root(path, "package.json") or vim.fs.root(path, ".git")
end

local function notice(payload)
  local channel = require("darkmatter.preview").window_channel()
  if channel then
    vim.rpcnotify(channel, "darkmatter_app", payload)
  end
end

local function show(root, url)
  shown = root
  notice({ kind = "open", url = url, root = root })
end

function M.stop(root)
  local server = servers[root]
  if not server then
    return
  end
  servers[root] = nil
  if server.job then
    pcall(vim.fn.jobstop, server.job)
  end
end

function M.close()
  if not shown then
    return
  end
  local root = shown
  shown = nil
  notice({ kind = "close" })
  if servers[root] and servers[root].started then
    M.stop(root)
  end
end

local function start(root, command, script)
  local job = require("darkmatter.busy").start("Starting " .. script .. " for the preview")
  local server = { started = true, output = {} }
  servers[root] = server
  local function on_output(_, lines)
    for _, line in ipairs(lines) do
      if line ~= "" then
        server.output[#server.output + 1] = line
        if #server.output > 40 then
          table.remove(server.output, 1)
        end
      end
      local url = not server.url and M.url_from(line)
      if url then
        server.url = url
        job.done("Previewing " .. url)
        show(root, url)
      end
    end
  end
  local ok, id = pcall(vim.fn.jobstart, command, {
    cwd = root,
    env = { FORCE_COLOR = "0", BROWSER = "none", NO_COLOR = "1" },
    on_stdout = on_output,
    on_stderr = on_output,
    on_exit = function(_, code)
      if servers[root] ~= server then
        return
      end
      servers[root] = nil
      if not server.url then
        local tail = table.concat(vim.list_slice(server.output, math.max(1, #server.output - 8)), "\n")
        job.done(
          ("%s stopped (code %d) before showing an address.\n%s"):format(script, code, tail),
          vim.log.levels.ERROR
        )
      elseif shown == root then
        shown = nil
        notice({ kind = "close" })
        vim.notify(script .. " stopped, so the preview closed.", vim.log.levels.WARN)
      end
    end,
  })
  if not ok or id <= 0 then
    servers[root] = nil
    return job.done("Could not run " .. table.concat(command, " "), vim.log.levels.ERROR)
  end
  server.job = id
  vim.defer_fn(function()
    if servers[root] == server and not server.url then
      job.done(
        script .. " has not shown an address yet. Open the preview with an address instead.",
        vim.log.levels.WARN
      )
    end
  end, M.timeout)
end

local function ask_address(root)
  vim.ui.input({ prompt = "Address of your running app: ", default = "http://localhost:5173/" }, function(text)
    local url = text and M.url_from(text)
    if not url then
      return text and vim.notify("Use a local address, such as http://localhost:3000.", vim.log.levels.WARN)
    end
    servers[root] = { url = url, started = false }
    show(root, url)
  end)
end

function M.open(options)
  options = options or {}
  local preview = require("darkmatter.preview")
  if not preview.available() then
    return vim.notify("The app preview needs the Darkmatter window: darkmatter --desktop", vim.log.levels.WARN)
  end
  local root = M.root(vim.api.nvim_buf_get_name(0))
  local html = require("darkmatter.html_preview")
  if not options.ask and html.is_html(vim.api.nvim_buf_get_name(0)) and not (root and M.dev_command(root)) then
    return html.open()
  end
  if not root then
    return vim.notify("Open a file from your project first.")
  end
  preview.close()
  local server = servers[root]
  if server and server.url and not options.ask then
    return show(root, server.url)
  end
  local command, script = M.dev_command(root)
  if options.ask or not command then
    return ask_address(root)
  end
  if server then
    return vim.notify(script .. " is still starting.")
  end
  if not require("darkmatter.trust").allows(root) then
    return vim.notify("Trust this project first, so it may run " .. script .. ".", vim.log.levels.WARN)
  end
  start(root, command, script)
end

function M.toggle()
  if shown then
    return M.close()
  end
  if require("darkmatter.html_preview").is_open() then
    return require("darkmatter.html_preview").stop()
  end
  M.open()
end

function M.is_open()
  return shown ~= nil
end

function M.resolve(root, file)
  if type(root) ~= "string" or type(file) ~= "string" or file == "" then
    return nil
  end
  file = file:gsub("^file://", ""):gsub("[?#].*$", "")
  file = file:gsub("^/@fs/", "/")
  local real_root = vim.uv.fs_realpath(root)
  if not real_root then
    return nil
  end
  local candidates = file:sub(1, 1) == "/" and { file, real_root .. file } or { real_root .. "/" .. file }
  for _, candidate in ipairs(candidates) do
    local real = vim.uv.fs_realpath(candidate)
    if real and (real == real_root or real:sub(1, #real_root + 1) == real_root .. "/") then
      local stat = vim.uv.fs_stat(real)
      if stat and stat.type == "file" then
        return real
      end
    end
  end
end

function M.pick(file, line, column)
  local root = shown
  local path = root and M.resolve(root, file)
  if not path then
    return vim.notify("That element's code is outside this project: " .. tostring(file), vim.log.levels.WARN)
  end
  line = math.max(1, math.floor(tonumber(line) or 1))
  column = math.max(1, math.floor(tonumber(column) or 1))
  local editor = vim.api.nvim_get_current_win()
  if vim.bo[vim.api.nvim_win_get_buf(editor)].buftype ~= "" then
    for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(window)].buftype == "" then
        editor = window
        break
      end
    end
    vim.api.nvim_set_current_win(editor)
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
  local last = vim.api.nvim_buf_line_count(0)
  pcall(vim.api.nvim_win_set_cursor, 0, { math.min(line, last), column - 1 })
  vim.cmd("normal! zz")
  require("darkmatter.motion").pulse()
end

function M.setup()
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("darkmatter_app_preview", { clear = true }),
    callback = function()
      for root in pairs(servers) do
        M.stop(root)
      end
    end,
  })
end

return M
