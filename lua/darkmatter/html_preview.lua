local parse = require("darkmatter.map.server").parse

local M = {}

local quiet_time = 30000
local settle_time = 200
local events_path = "/__darkmatter/events"

local types = {
  html = "text/html; charset=utf-8",
  htm = "text/html; charset=utf-8",
  css = "text/css; charset=utf-8",
  js = "text/javascript; charset=utf-8",
  mjs = "text/javascript; charset=utf-8",
  json = "application/json; charset=utf-8",
  map = "application/json; charset=utf-8",
  txt = "text/plain; charset=utf-8",
  xml = "application/xml; charset=utf-8",
  svg = "image/svg+xml",
  png = "image/png",
  jpg = "image/jpeg",
  jpeg = "image/jpeg",
  gif = "image/gif",
  webp = "image/webp",
  avif = "image/avif",
  ico = "image/x-icon",
  woff = "font/woff",
  woff2 = "font/woff2",
  ttf = "font/ttf",
  otf = "font/otf",
  mp4 = "video/mp4",
  webm = "video/webm",
  mp3 = "audio/mpeg",
  wav = "audio/wav",
  wasm = "application/wasm",
}

local reasons = { [200] = "OK", [403] = "Forbidden", [404] = "Not Found", [405] = "Method Not Allowed" }

local reload_script = [[
<script data-darkmatter-live>
(() => {
  const key = 'darkmatter-scroll:' + location.pathname
  const saved = sessionStorage.getItem(key)
  if (saved !== null) {
    sessionStorage.removeItem(key)
    addEventListener('load', () => scrollTo(0, Number(saved)))
  }
  const swapStyles = (path) => {
    let found = false
    for (const link of document.querySelectorAll('link[rel~="stylesheet"]')) {
      const address = new URL(link.href, location.href)
      if (address.origin !== location.origin || address.pathname !== path) continue
      address.searchParams.set('darkmatter', String(Date.now()))
      link.href = address.href
      found = true
    }
    return found
  }
  const events = new EventSource('/__darkmatter/events')
  events.onmessage = (event) => {
    const message = JSON.parse(event.data)
    if (message.kind === 'css' && swapStyles(message.path)) return
    if (message.kind === 'open' && message.path !== location.pathname) {
      location.href = message.path
      return
    }
    sessionStorage.setItem(key, String(scrollY))
    location.reload()
  }
})()
</script>
]]

local server

function M.is_html(path)
  return type(path) == "string" and (path:match("%.html?$") ~= nil)
end

local function extension(path)
  return (path:match("%.([%w]+)$") or ""):lower()
end

function M.relative(root, path)
  local real_root = vim.uv.fs_realpath(root)
  local real = vim.uv.fs_realpath(path)
  if not real_root or not real or real:sub(1, #real_root + 1) ~= real_root .. "/" then
    return nil
  end
  return real:sub(#real_root + 1)
end

function M.resolve(root, target)
  local path = vim.uri_decode(target)
  for segment in path:gmatch("[^/]+") do
    if segment:sub(1, 1) == "." then
      return nil
    end
  end
  local full = root .. path
  if vim.fn.isdirectory(full) == 1 then
    full = full:gsub("/$", "") .. "/index.html"
  end
  if vim.fn.filereadable(full) ~= 1 or not M.relative(root, full) then
    return nil
  end
  return vim.uv.fs_realpath(full)
end

local function buffer_text(path)
  local buffer = vim.fn.bufnr(path)
  if buffer < 0 or not vim.api.nvim_buf_is_loaded(buffer) or not vim.bo[buffer].modified then
    return nil
  end
  local text = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n")
  return vim.bo[buffer].eol and text .. "\n" or text
end

function M.content(path)
  local text = buffer_text(path)
  if not text then
    local file = io.open(path, "rb")
    if not file then
      return nil
    end
    text = file:read("*a")
    file:close()
  end
  if M.is_html(path) then
    local at = text:lower():match(".*()</body>")
    text = at and (text:sub(1, at - 1) .. reload_script .. text:sub(at)) or (text .. reload_script)
  end
  return text
end

local function close(client)
  if not client:is_closing() then
    client:close()
  end
end

local function respond(client, status, kind, body)
  if client:is_closing() then
    return
  end
  client:write(
    ("HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\n\r\n%s"):format(
      status,
      reasons[status],
      kind,
      #body,
      body
    ),
    function()
      close(client)
    end
  )
end

local function answer(client, request)
  if not server or not request or request.headers.host ~= server.host then
    return respond(client, 403, types.txt, "")
  end
  if request.method ~= "GET" then
    return respond(client, 405, types.txt, "")
  end
  if request.path == events_path then
    server.listeners[client] = true
    server.last_seen = vim.uv.now()
    client:write("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-store\r\n\r\n: live\n\n")
    return
  end
  local path = M.resolve(server.root, request.path)
  local body = path and M.content(path)
  if not body then
    return respond(client, 404, types.txt, "Not found")
  end
  respond(client, 200, types[extension(path)] or "application/octet-stream", body)
end

local function accept()
  local client = vim.uv.new_tcp()
  server.socket:accept(client)
  local received = ""
  client:read_start(function(problem, chunk)
    if problem or not chunk then
      if server then
        server.listeners[client] = nil
      end
      return close(client)
    end
    if received == nil then
      return
    end
    received = received .. chunk
    if received:find("\r\n\r\n", 1, true) or #received > 8192 then
      local text = received
      received = nil
      vim.schedule(function()
        answer(client, #text <= 8192 and parse(text) or nil)
      end)
    end
  end)
end

local function tell(message)
  if not server then
    return
  end
  local line = "data: " .. vim.json.encode(message) .. "\n\n"
  for client in pairs(server.listeners) do
    if client:is_closing() then
      server.listeners[client] = nil
    else
      client:write(line)
    end
  end
end

local function notice(payload)
  local channel = require("darkmatter.preview").window_channel()
  if channel then
    vim.rpcnotify(channel, "darkmatter_app", payload)
  end
end

function M.stop()
  if not server then
    return
  end
  local stopping = server
  server = nil
  stopping.watch:close()
  stopping.settle:close()
  for client in pairs(stopping.listeners) do
    close(client)
  end
  stopping.socket:close()
  notice({ kind = "close", url = stopping.opened })
end

local function start(root)
  local socket = assert(vim.uv.new_tcp())
  assert(socket:bind("127.0.0.1", 0))
  server = {
    root = root,
    socket = socket,
    host = "127.0.0.1:" .. socket:getsockname().port,
    listeners = {},
    last_seen = vim.uv.now(),
    watch = assert(vim.uv.new_timer()),
    settle = assert(vim.uv.new_timer()),
  }
  assert(socket:listen(16, function(problem)
    if not problem and server then
      accept()
    end
  end))
  server.watch:start(
    10000,
    10000,
    vim.schedule_wrap(function()
      if not server then
        return
      end
      tell({ kind = "alive" })
      if next(server.listeners) then
        server.last_seen = vim.uv.now()
      elseif vim.uv.now() - server.last_seen > quiet_time then
        M.stop()
      end
    end)
  )
end

function M.address(path)
  local relative = server and M.relative(server.root, path)
  return relative and ("http://%s%s"):format(server.host, relative)
end

function M.is_open()
  return server ~= nil
end

function M.open(path)
  path = path or vim.api.nvim_buf_get_name(0)
  local preview = require("darkmatter.preview")
  if not preview.available() then
    return vim.notify("The live preview needs the Darkmatter window: darkmatter --desktop", vim.log.levels.WARN)
  end
  if not M.is_html(path) or vim.fn.filereadable(path) ~= 1 then
    return vim.notify("Open a saved HTML file first, then choose Live HTML Preview.")
  end
  local root = require("darkmatter.app_preview").root(path) or vim.fs.dirname(path)
  if server and server.root ~= root then
    M.stop()
  end
  if not server then
    start(root)
  end
  local address = M.address(path)
  if not address then
    return vim.notify("That file is outside the project.", vim.log.levels.WARN)
  end
  preview.close()
  server.opened = address
  server.page = address:sub(#("http://" .. server.host) + 1)
  notice({ kind = "open", url = address, root = root, title = "Live preview" })
end

local function changed(event)
  if not server or vim.bo[event.buf].buftype ~= "" then
    return
  end
  local path = vim.api.nvim_buf_get_name(event.buf)
  local relative = path ~= "" and M.relative(server.root, path)
  if not relative then
    return
  end
  server.settle:stop()
  server.settle:start(
    settle_time,
    0,
    vim.schedule_wrap(function()
      tell({ kind = extension(relative) == "css" and "css" or "reload", path = relative })
    end)
  )
end

local function entered(event)
  if not server then
    return
  end
  local path = vim.api.nvim_buf_get_name(event.buf)
  local relative = M.is_html(path) and M.relative(server.root, path)
  if relative and relative ~= server.page then
    server.page = relative
    tell({ kind = "open", path = relative })
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_html_preview", { clear = true })
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufWritePost" }, { group = group, callback = changed })
  vim.api.nvim_create_autocmd("BufEnter", { group = group, callback = entered })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.stop })
end

return M
