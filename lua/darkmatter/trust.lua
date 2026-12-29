local state = require("darkmatter.state")

local M = {}

local home = vim.uv.fs_realpath(vim.uv.os_homedir()) or vim.uv.os_homedir()
local asked = {}
local remembered

local installed = vim.tbl_map(vim.fs.normalize, {
  "/usr",
  "/opt",
  "/nix/store",
  "/Library/Developer",
  "/Applications",
  home .. "/.cargo/registry",
  home .. "/.rustup/toolchains",
  home .. "/go/pkg",
  home .. "/.nvm/versions",
  vim.fn.stdpath("data"),
  vim.fn.stdpath("config"),
})

local quiet_git = {
  { "core.fsmonitor", "false" },
  { "core.hooksPath", "/dev/null" },
}

local function real(path)
  path = vim.fs.normalize(path)
  local tail = {}
  local head = path
  while head ~= "/" and head ~= "." do
    local found = vim.uv.fs_realpath(head)
    if found then
      return vim.fs.normalize(#tail > 0 and found .. "/" .. table.concat(tail, "/") or found)
    end
    table.insert(tail, 1, vim.fs.basename(head))
    head = vim.fs.dirname(head)
  end
  return path
end

local function inside(path, folder)
  return path == folder or vim.startswith(path, folder == "/" and "/" or folder .. "/")
end

local function trusted()
  if remembered then
    return remembered
  end
  if not vim.uv.fs_stat(state.trust_file) then
    local folders = vim.tbl_map(function(project)
      return real(project.path)
    end, state.read(state.projects_file).items or {})
    state.write(state.trust_file, { folders = folders })
  end
  remembered = vim.tbl_filter(function(folder)
    return type(folder) == "string" and folder ~= "/" and folder ~= home
  end, state.read(state.trust_file).folders or {})
  return remembered
end

function M.folder_of(path)
  path = real(path)
  local folder = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  local working = real(vim.fn.getcwd())
  if working ~= home and working ~= "/" and inside(folder, working) then
    return working
  end
  local root = vim.fs.root(folder, ".git")
  return root and root ~= home and root ~= "/" and real(root) or folder
end

function M.allows(path)
  if path == "" then
    return M.allows(vim.fn.getcwd())
  end
  path = real(path)
  local folder = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  if folder == home then
    return true
  end
  for _, known in ipairs(installed) do
    if inside(path, known) then
      return true
    end
  end
  return vim.iter(trusted()):any(function(known)
    return inside(path, known)
  end)
end

local function buffer_allowed(buffer)
  buffer = (not buffer or buffer == 0) and vim.api.nvim_get_current_buf() or buffer
  return not vim.api.nvim_buf_is_valid(buffer) or M.allows(vim.api.nvim_buf_get_name(buffer))
end

local function calm_git()
  local allowed = M.allows(vim.fn.getcwd())
  if allowed and not vim.g.darkmatter_calm_git then
    return
  end
  vim.g.darkmatter_calm_git = not allowed
  vim.env.GIT_CONFIG_COUNT = not allowed and tostring(#quiet_git) or nil
  for index, pair in ipairs(quiet_git) do
    vim.env["GIT_CONFIG_KEY_" .. index - 1] = not allowed and pair[1] or nil
    vim.env["GIT_CONFIG_VALUE_" .. index - 1] = not allowed and pair[2] or nil
  end
end

local function wake()
  calm_git()
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buffer) and vim.bo[buffer].buftype == "" and vim.bo[buffer].filetype ~= "" then
      vim.api.nvim_exec_autocmds("FileType", { buffer = buffer, modeline = false })
    end
  end
  vim.cmd.redrawtabline()
end

function M.forget()
  remembered = nil
end

function M.trust(folder)
  folder = real(folder)
  if folder == home or folder == "/" then
    return vim.notify("That folder is too wide to trust. Open one project instead.", vim.log.levels.WARN)
  end
  if not M.allows(folder) then
    local folders = vim.list_extend({ folder }, trusted())
    state.write(state.trust_file, { folders = folders })
    remembered = nil
  end
  wake()
end

function M.distrust(folder)
  folder = real(folder)
  state.write(state.trust_file, {
    folders = vim.tbl_filter(function(known)
      return not inside(folder, known)
    end, trusted()),
  })
  remembered = nil
  asked[folder] = true
  calm_git()
  for _, client in ipairs(vim.lsp.get_clients()) do
    if client.config.root_dir and not M.allows(client.config.root_dir) then
      client:stop(true)
    end
  end
  vim.cmd.redrawtabline()
end

function M.ask(folder, again)
  if asked[folder] and not again or M.allows(folder) or #vim.api.nvim_list_uis() == 0 then
    return
  end
  asked[folder] = true
  vim.ui.select({ "Only look, run nothing", "Trust this project" }, {
    prompt = "Trust " .. vim.fs.basename(folder) .. "? Its files can run code",
  }, function(choice)
    if choice == "Trust this project" then
      M.trust(folder)
    else
      vim.notify("Only looking. Checks, formatting and debugging are off.\nChange it with File › Project Trust.")
    end
  end)
end

function M.change()
  local path = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  local folder = M.folder_of(path ~= "" and path or vim.fn.getcwd())
  if not M.allows(folder) then
    return M.ask(folder, true)
  end
  vim.ui.select({ "Keep trusting it", "Only look, run nothing" }, {
    prompt = vim.fn.fnamemodify(folder, ":~") .. " is trusted",
  }, function(choice)
    if choice == "Only look, run nothing" then
      M.distrust(folder)
      vim.notify("Only looking now. Checks, formatting and debugging are off.")
    end
  end)
end

local function refuse()
  vim.notify(
    "This project is not trusted, so nothing in it runs.\nChange it with File › Project Trust.",
    vim.log.levels.WARN
  )
end

local function only_trusted(loaded, names)
  for _, name in ipairs(names) do
    local action = loaded[name]
    if action then
      loaded[name] = function(...)
        if not M.allows(vim.fn.getcwd()) or not buffer_allowed() then
          return refuse()
        end
        return action(...)
      end
    end
  end
end

local guarded = {}

M.guards = {
  conform = function(conform)
    local list, to_run, format = conform.list_formatters, conform.list_formatters_to_run, conform.format
    conform.list_formatters = function(buffer)
      return buffer_allowed(buffer) and list(buffer) or {}
    end
    conform.list_formatters_to_run = function(buffer)
      if not buffer_allowed(buffer) then
        return {}, false
      end
      return to_run(buffer)
    end
    conform.format = function(options, done)
      if not buffer_allowed(options and options.bufnr) then
        return false
      end
      return format(options, done)
    end
  end,
  lint = function(lint)
    local try = lint.try_lint
    lint.try_lint = function(...)
      if buffer_allowed() then
        return try(...)
      end
    end
  end,
  dap = function(dap)
    only_trusted(dap, { "run", "continue", "run_last" })
  end,
  overseer = function(overseer)
    only_trusted(overseer, { "run_task", "run_template", "new_task" })
  end,
}

function M.guard(module)
  return function()
    if not guarded[module] then
      guarded[module] = true
      M.guards[module](require(module))
    end
  end
end

local function guard_servers()
  local start = vim.lsp.start
  vim.lsp.start = function(config, options)
    local root = type(config.root_dir) == "string" and config.root_dir or nil
    if not buffer_allowed(options and options.bufnr) or root and not M.allows(root) then
      return
    end
    return start(config, options)
  end
end

function M.prepare()
  vim.o.exrc = false
  vim.o.modeline = false
  guard_servers()
  calm_git()
end

local function ask_about(path)
  if path ~= "" and not path:find("^%a[%w+.-]*://") and not M.allows(path) then
    M.ask(M.folder_of(path))
  end
end

local function ask_here()
  local working = real(vim.fn.getcwd())
  if working ~= home and working ~= "/" then
    M.ask(working)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_trust", { clear = true })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      calm_git()
      vim.schedule(ask_here)
    end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = function(event)
      if vim.bo[event.buf].buftype == "" then
        vim.schedule(function()
          ask_about(event.match)
        end)
      end
    end,
  })
  vim.schedule(function()
    ask_here()
    if vim.bo.buftype == "" then
      ask_about(vim.api.nvim_buf_get_name(0))
    end
  end)
end

return M
