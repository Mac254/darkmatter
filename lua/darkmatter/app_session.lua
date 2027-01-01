local state = require("darkmatter.state")

local M = {}

local ready = false
local timer
local pending = {}

function M.file_for(root)
  return ("%s/sessions/%s.json"):format(vim.fn.stdpath("data"), vim.fn.sha256(root):sub(1, 16))
end

local function inside(root, path)
  return path:sub(1, #root + 1) == root .. "/"
end

local function editor_window()
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buffer = vim.api.nvim_win_get_buf(window)
    if vim.api.nvim_win_get_config(window).relative == "" and vim.bo[buffer].buftype == "" then
      return window
    end
  end
  return vim.api.nvim_get_current_win()
end

local function claude_chat()
  local buttons = require("darkmatter.panel_buttons")
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buffer) and vim.bo[buffer].buftype == "terminal" and buttons.is_claude(buffer) then
      local ok, pid = pcall(vim.fn.jobpid, vim.b[buffer].terminal_job_id)
      if ok and pid then
        local chat = require("darkmatter.reload").chat(pid)
        return { id = chat.id, cwd = chat.cwd, visible = #vim.fn.win_findbuf(buffer) > 0 }
      end
    end
  end
end

local function terminal_open()
  local buttons = require("darkmatter.panel_buttons")
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buffer].buftype == "terminal" and not buttons.is_claude(buffer) and #vim.fn.win_findbuf(buffer) > 0 then
      return true
    end
  end
  return false
end

function M.snapshot(root)
  local current = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(editor_window()))
  local files = {}
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buffer)
    if vim.bo[buffer].buflisted and vim.bo[buffer].buftype == "" and name ~= "" and inside(root, name) then
      local window = vim.fn.win_findbuf(buffer)[1]
      local cursor = window and vim.api.nvim_win_get_cursor(window)
        or pending[name]
        or (vim.api.nvim_buf_is_loaded(buffer) and vim.api.nvim_buf_get_mark(buffer, '"'))
        or { 1, 0 }
      files[#files + 1] = { path = name, cursor = cursor }
    end
  end
  return {
    files = files,
    current = inside(root, current) and current or nil,
    claude = claude_chat(),
    terminal = terminal_open(),
  }
end

function M.save()
  if not ready or vim.g.darkmatter_app ~= 1 then
    return
  end
  local root = vim.fn.getcwd()
  pcall(state.write, M.file_for(root), M.snapshot(root))
end

function M.queue()
  if not ready then
    return
  end
  timer = timer or assert(vim.uv.new_timer())
  timer:stop()
  timer:start(800, 0, vim.schedule_wrap(M.save))
end

local function remember_cursor(buffer, path, cursor)
  pending[path] = cursor
  vim.api.nvim_create_autocmd("BufWinEnter", {
    buffer = buffer,
    once = true,
    callback = function()
      vim.schedule(function()
        pcall(vim.api.nvim_win_set_cursor, 0, cursor)
        pending[path] = nil
      end)
    end,
  })
end

local function open_claude(chat)
  local reload = require("darkmatter.reload")
  local here = vim.fn.getcwd()
  local moved = chat.cwd and chat.cwd ~= here and vim.fn.isdirectory(chat.cwd) == 1
  if moved then
    vim.fn.chdir(chat.cwd)
  end
  require("darkmatter.claude").run("ClaudeCode" .. reload.claude_arguments({ known = true, id = chat.id }))
  if moved then
    vim.fn.chdir(here)
  end
  if not chat.visible then
    vim.defer_fn(function()
      require("darkmatter.claude").run("ClaudeCode")
    end, 300)
  end
end

function M.restore(saved)
  local root = vim.fn.getcwd()
  saved = saved or state.read(M.file_for(root))
  local window = editor_window()
  local shown
  for _, file in ipairs(saved.files or {}) do
    if type(file.path) == "string" and inside(root, file.path) and vim.fn.filereadable(file.path) == 1 then
      local buffer = vim.fn.bufadd(file.path)
      vim.bo[buffer].buflisted = true
      if type(file.cursor) == "table" then
        remember_cursor(buffer, file.path, file.cursor)
      end
      if file.path == saved.current or not shown then
        shown = file.path
      end
    end
  end
  if shown then
    vim.api.nvim_win_call(window, function()
      vim.cmd.edit(vim.fn.fnameescape(shown))
    end)
  end
  if saved.terminal then
    Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
  end
  if type(saved.claude) == "table" then
    vim.api.nvim_set_current_win(window)
    open_claude(saved.claude)
  end
  vim.defer_fn(function()
    if vim.api.nvim_win_is_valid(window) then
      vim.api.nvim_set_current_win(window)
    end
    ready = true
  end, 400)
  return shown ~= nil
end

function M.pause()
  ready = false
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_app_session", { clear = true })
  vim.api.nvim_create_autocmd(
    { "BufEnter", "BufDelete", "BufWinEnter", "CursorHold", "TermOpen", "TermClose", "WinClosed" },
    {
      group = group,
      callback = M.queue,
    }
  )
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.save })
  local function start()
    if vim.g.darkmatter_app == 1 and vim.fn.argc() == 0 then
      vim.schedule(function()
        M.restore()
      end)
    end
  end
  if vim.v.vim_did_enter == 1 then
    return start()
  end
  vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = start })
end

return M
