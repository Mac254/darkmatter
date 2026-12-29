local M = {}

local data = vim.fn.stdpath("data")
local config = vim.fn.stdpath("config")

M.extensions_file = data .. "/extensions.json"
M.settings_file = data .. "/settings.json"
M.projects_file = data .. "/projects.json"
M.trust_file = data .. "/trust.json"
M.reviewed_folder = data .. "/reviewed"
M.background_file = data .. "/background"
M.lock_file = data .. "/lazy-lock.json"
M.shipped_lock_file = config .. "/lazy-lock.json"

function M.read(path)
  local file = io.open(path, "r")
  if not file then
    return {}
  end
  local content = file:read("*a")
  file:close()
  local ok, decoded = pcall(vim.json.decode, content)
  return ok and type(decoded) == "table" and decoded or {}
end

function M.write(path, value)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local temporary = path .. ".tmp"
  local file = assert(io.open(temporary, "w"))
  file:write(vim.json.encode(value))
  file:close()
  assert(vim.uv.fs_rename(temporary, path))
end

function M.get(key)
  return M.read(M.settings_file)[key]
end

function M.set(key, value)
  local settings = M.read(M.settings_file)
  settings[key] = value
  M.write(M.settings_file, settings)
end

function M.merge_lock()
  local shipped = M.read(M.shipped_lock_file)
  if next(shipped) then
    M.write(M.lock_file, vim.tbl_extend("force", M.read(M.lock_file), shipped))
  end
end

function M.has_user_plugins()
  return #vim.fn.glob(config .. "/lua/user/plugins/*.lua", true, true) > 0
end

function M.prepare()
  if not vim.uv.fs_stat(M.extensions_file) then
    M.write(M.extensions_file, {
      extras = require("darkmatter.catalog").default_modules(),
      install_version = 8,
      news = vim.empty_dict(),
      version = 8,
    })
  end
  if not vim.uv.fs_stat(M.lock_file) then
    M.merge_lock()
  end
end

return M
