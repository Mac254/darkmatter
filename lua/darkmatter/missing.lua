local M = {}

local on_disk = {}
local flagged = {}
local waiting = false

local function exists(buffer)
  return vim.uv.fs_stat(vim.api.nvim_buf_get_name(buffer)) ~= nil
end

local function is_file(buffer)
  return vim.api.nvim_buf_is_valid(buffer)
    and vim.bo[buffer].buflisted
    and vim.bo[buffer].buftype == ""
    and vim.api.nvim_buf_get_name(buffer) ~= ""
end

function M.is_missing(buffer)
  return flagged[buffer] == true
end

function M.refresh()
  local now, found = {}, 0
  for buffer in pairs(on_disk) do
    if not is_file(buffer) then
      on_disk[buffer] = nil
    elseif not exists(buffer) then
      now[buffer] = true
      found = found + (flagged[buffer] and 0 or 1)
    end
  end
  if vim.deep_equal(now, flagged) then
    return
  end
  flagged = now
  vim.cmd("redrawstatus!")
  if found > 0 then
    local subject = found == 1 and "1 open file is" or found .. " open files are"
    vim.notify(
      subject .. " no longer on disk.\nThis is normal after changing branch.\nTheir tabs are crossed out.",
      vim.log.levels.WARN
    )
  end
end

local function refresh_soon()
  if waiting then
    return
  end
  waiting = true
  vim.defer_fn(function()
    waiting = false
    M.refresh()
  end, 100)
end

local function remember(event)
  if is_file(event.buf) and exists(event.buf) then
    on_disk[event.buf] = true
  end
  refresh_soon()
end

local function file_changed()
  if vim.v.fcs_reason ~= "deleted" and vim.v.fcs_choice == "" then
    vim.v.fcs_choice = "ask"
  end
  refresh_soon()
end

function M.folder_exists(path)
  return vim.uv.fs_stat(vim.fs.dirname(path)) ~= nil
end

local function guard_file_list()
  local scan = require("neo-tree.sources.filesystem.lib.fs_scan")
  local get_items = scan.get_items
  scan.get_items = function(state, parent, reveal, ...)
    if reveal and not M.folder_exists(reveal) then
      reveal = nil
    end
    return get_items(state, parent, reveal, ...)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_missing", { clear = true })
  vim.api.nvim_create_autocmd("FileChangedShell", { group = group, callback = file_changed })
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, { group = group, callback = remember })
  vim.api.nvim_create_autocmd({ "BufEnter", "FileChangedShellPost", "FocusGained", "TermLeave" }, {
    group = group,
    callback = refresh_soon,
  })
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    remember({ buf = buffer })
  end
  if package.loaded["neo-tree"] then
    return guard_file_list()
  end
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "LazyLoad",
    callback = function(event)
      if event.data == "neo-tree.nvim" then
        guard_file_list()
        return true
      end
    end,
  })
end

return M
