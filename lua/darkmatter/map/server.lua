local M = {}

local largest_request = 8192
local quiet_time = 45000

local types = { html = "text/html", css = "text/css", js = "text/javascript", json = "application/json" }
local pages = {
  ["/"] = { "index.html", "html" },
  ["/map.css"] = { "map.css", "css" },
  ["/map.js"] = { "map.js", "js" },
  ["/layout.js"] = { "layout.js", "js" },
}
local reasons = { [200] = "OK", [400] = "Bad Request", [403] = "Forbidden", [404] = "Not Found", [409] = "Conflict" }

local protection = table.concat({
  "Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; "
    .. "base-uri 'none'; form-action 'none'; frame-ancestors 'none'; require-trusted-types-for 'script'; trusted-types 'none'",
  "X-Content-Type-Options: nosniff",
  "X-Frame-Options: DENY",
  "Referrer-Policy: no-referrer",
  "Cross-Origin-Resource-Policy: same-origin",
  "Cross-Origin-Opener-Policy: same-origin",
  "Permissions-Policy: camera=(), microphone=(), geolocation=()",
  "Cache-Control: no-store",
}, "\r\n")

local function secret()
  return (vim.uv.random(32):gsub(".", function(byte)
    return ("%02x"):format(byte:byte())
  end))
end

local function same(first, second)
  return type(first) == "string"
    and type(second) == "string"
    and vim.fn.sha256(first .. "|") == vim.fn.sha256(second .. "|")
end

function M.parse(text)
  local head = text:match("^(.-)\r\n\r\n")
  if not head then
    return
  end
  local lines = vim.split(head, "\r\n", { plain = true })
  local method, target = lines[1]:match("^(%u+) (/%S*) HTTP/1%.1$")
  if not method then
    return
  end
  local request = { method = method, path = target:match("^[^?]*"), query = {}, headers = {} }
  for name, value in (target:match("%?(.*)$") or ""):gmatch("([%w_]+)=([^&]*)") do
    request.query[name] = vim.uri_decode(value)
  end
  for index = 2, #lines do
    local name, value = lines[index]:match("^([%w%-]+):%s*(.-)%s*$")
    if not name or request.headers[name:lower()] then
      return
    end
    request.headers[name:lower()] = value
  end
  return request
end

local Server = {}
Server.__index = Server

function Server:allowed(request)
  local origin = request.headers.origin
  return request.headers.host == self.host and (not origin or origin == "http://" .. self.host)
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
    ("HTTP/1.1 %d %s\r\nContent-Type: %s; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n%s\r\n\r\n%s"):format(
      status,
      reasons[status],
      types[kind],
      #body,
      protection,
      body
    ),
    function()
      close(client)
    end
  )
end

function Server:answer(client, request)
  local function refuse(status)
    respond(client, status, "json", "{}")
  end
  if not request then
    return refuse(400)
  end
  if not self:allowed(request) then
    return refuse(403)
  end
  local page = pages[request.path]
  if page and request.method == "GET" then
    local file = io.open(vim.fn.stdpath("config") .. "/assets/map/" .. page[1], "rb")
    if not file then
      return refuse(404)
    end
    local body = file:read("*a")
    file:close()
    return respond(client, 200, page[2], body)
  end
  if request.method ~= "POST" then
    return refuse(404)
  end
  if request.path == "/session" then
    if not self.ticket or not same(request.headers["x-ticket"], self.ticket) then
      return refuse(403)
    end
    self.ticket = nil
    self.key = secret()
    return respond(client, 200, "json", vim.json.encode({ key = self.key }))
  end
  if not self.key or not same(request.headers["x-key"], self.key) then
    return refuse(403)
  end
  if request.path == "/events" then
    self.listeners[client] = true
    client:write(
      "HTTP/1.1 200 OK\r\nContent-Type: application/x-ndjson\r\nConnection: close\r\n" .. protection .. "\r\n\r\n{}\n"
    )
    return
  end
  local handler = self.handlers[request.path]
  if not handler then
    return refuse(404)
  end
  local ok, status, result = pcall(handler, request.query)
  if not ok then
    return refuse(400)
  end
  respond(client, status, "json", vim.json.encode(result or vim.empty_dict()))
end

function Server:accept()
  local client = vim.uv.new_tcp()
  self.socket:accept(client)
  local received = ""
  local answered = false
  local patience = vim.uv.new_timer()
  patience:start(5000, 0, function()
    patience:close()
    if not answered then
      close(client)
    end
  end)
  client:read_start(function(problem, chunk)
    if problem or not chunk then
      self.listeners[client] = nil
      return close(client)
    end
    if answered then
      return
    end
    received = received .. chunk
    local complete = received:find("\r\n\r\n", 1, true)
    if complete or #received > largest_request then
      answered = true
      vim.schedule(function()
        self:answer(client, complete and #received <= largest_request and M.parse(received) or nil)
      end)
    end
  end)
end

function Server:listening()
  return next(self.listeners) ~= nil
end

function Server:tell(message)
  local line = vim.json.encode(message) .. "\n"
  for client in pairs(self.listeners) do
    if client:is_closing() then
      self.listeners[client] = nil
    else
      client:write(line, function(problem)
        if problem then
          self.listeners[client] = nil
          close(client)
        end
      end)
    end
  end
end

function Server:new_ticket()
  self.ticket = secret()
  self.last_seen = vim.uv.now()
  return ("http://%s/#%s"):format(self.host, self.ticket)
end

function Server:stop()
  if self.stopped then
    return
  end
  self.stopped = true
  self.watch:close()
  for client in pairs(self.listeners) do
    close(client)
  end
  self.listeners = {}
  self.socket:close()
  if self.on_stop then
    vim.schedule(self.on_stop)
  end
end

function M.start(handlers, on_stop)
  local socket = assert(vim.uv.new_tcp())
  assert(socket:bind("127.0.0.1", 0))
  local server = setmetatable({
    socket = socket,
    handlers = handlers,
    listeners = {},
    host = "127.0.0.1:" .. socket:getsockname().port,
    last_seen = vim.uv.now(),
    on_stop = on_stop,
    watch = vim.uv.new_timer(),
  }, Server)
  assert(socket:listen(16, function(problem)
    if not problem then
      server:accept()
    end
  end))
  server.watch:start(5000, 5000, function()
    server:tell({ kind = "alive" })
    if server:listening() then
      server.last_seen = vim.uv.now()
    elseif vim.uv.now() - server.last_seen > quiet_time then
      server:stop()
    end
  end)
  return server
end

return M
