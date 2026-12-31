local M = {}

local setting = "type_directly"
local group_name = "darkmatter_direct"
local saved = {}
local left_insert = false
local pending = false
local active = false

local shortcuts = {
  "<C-n>",
  "<C-p>",
  "<C-S-p>",
  "<C-f>",
  "<C-S-f>",
  "<C-S-o>",
  "<C-S-e>",
  "<C-S-g>",
  "<C-S-m>",
  "<C-S-x>",
  "<C-S-r>",
  "<C-q>",
  "<C-.>",
  "<C-=>",
  "<C-->",
  "<C-0>",
  "<C-LeftMouse>",
  "<A-Left>",
  "<A-Right>",
  "<A-F12>",
  "<F2>",
  "<F5>",
  "<S-F5>",
  "<F7>",
  "<S-F7>",
  "<F8>",
  "<S-F8>",
  "<F9>",
  "<F10>",
  "<F11>",
  "<S-F11>",
  "<F12>",
  "<S-F12>",
}

local selection_shortcuts = { "<C-/>", "<C-_>", "<C-.>", "<A-Up>", "<A-Down>", "<A-c>" }

function M.enabled()
  local chosen = require("darkmatter.state").get(setting)
  if vim.g.darkmatter_app == 1 then
    return chosen ~= false
  end
  return chosen == true
end

function M.editable(window)
  window = window or vim.api.nvim_get_current_win()
  local buffer = vim.api.nvim_win_get_buf(window)
  return vim.bo[buffer].buftype == ""
    and vim.bo[buffer].modifiable
    and not vim.bo[buffer].readonly
    and vim.api.nvim_win_get_config(window).relative == ""
    and vim.fn.getcmdwintype() == ""
end

local function start()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local stopped = vim.api.nvim_buf_get_mark(0, "^")
  local line = vim.api.nvim_get_current_line()
  local following = cursor[2] + #vim.fn.matchstr(line:sub(cursor[2] + 1), "^.")
  if left_insert and stopped[1] == cursor[1] and stopped[2] == following and following > cursor[2] then
    if following >= #line then
      return vim.cmd("startinsert!")
    end
    vim.api.nvim_win_set_cursor(0, { cursor[1], following })
  end
  vim.cmd.startinsert()
end

local function leave_if_locked()
  local typing = vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
  if typing and not M.editable() and (vim.bo.buftype == "" or not vim.bo.modifiable) then
    vim.cmd.stopinsert()
  end
end

local function sync()
  pending = false
  if not active then
    return
  end
  leave_if_locked()
  if not M.editable() or vim.fn.reg_recording() ~= "" or vim.fn.reg_executing() ~= "" then
    return
  end
  local mode = vim.api.nvim_get_mode().mode
  if mode == "n" then
    start()
  elseif mode == "v" or mode == "V" or mode == "\22" then
    vim.api.nvim_feedkeys(vim.keycode("<C-g>"), "n", false)
  end
end

local function queue()
  if not pending then
    pending = true
    vim.schedule(sync)
  end
end

local function map(mode, lhs, rhs, opts)
  local original = vim.fn.maparg(lhs, mode, false, true)
  saved[#saved + 1] = { mode = mode, lhs = lhs, original = original.buffer == 0 and original or nil }
  vim.keymap.set(mode, lhs, rhs, opts)
end

local function add_keys()
  if #saved > 0 then
    return
  end
  for _, lhs in ipairs(shortcuts) do
    if vim.fn.maparg(lhs, "n") ~= "" or vim.fn.maparg(lhs, "n", false, true).callback then
      map("i", lhs, function()
        vim.api.nvim_feedkeys(vim.keycode("<C-\\><C-n>`^" .. lhs), "im", false)
      end, { desc = vim.fn.maparg(lhs, "n", false, true).desc })
    end
  end
  for _, lhs in ipairs(selection_shortcuts) do
    map("s", lhs, "<C-g>" .. lhs, { remap = true, silent = true })
  end
  for _, lhs in ipairs({ "<C-/>", "<C-_>" }) do
    map("i", lhs, "<C-\\><C-n>gccgi", { remap = true, desc = "Toggle comment" })
  end
  map("i", "<A-Up>", "<A-k>", { remap = true, desc = "Move line up" })
  map("i", "<A-Down>", "<A-j>", { remap = true, desc = "Move line down" })
  map("i", "<C-s>", "<Cmd>write<CR>", { desc = "Save file" })
  map("i", "<Space>", "<C-g>u<Space>", {})
  local escape = vim.fn.maparg("<Esc>", "i", false, true).callback
  map("i", "<Esc>", function()
    local keys = escape and escape() or "<Esc>"
    if not M.editable() or vim.fn.pumvisible() == 1 then
      return keys
    end
    local box = vim.b.lsp_floating_preview
    vim.schedule(function()
      if box and vim.api.nvim_win_is_valid(box) then
        vim.api.nvim_win_close(box, true)
      end
      local ok, completion = pcall(require, "blink.cmp")
      if ok then
        completion.hide()
      end
    end)
    return ""
  end, { expr = true, desc = "Close suggestions and clear search" })
end

local function remove_keys()
  for index = #saved, 1, -1 do
    local entry = saved[index]
    pcall(vim.keymap.del, entry.mode, entry.lhs)
    if entry.original then
      vim.fn.mapset(entry.mode, false, entry.original)
    end
  end
  saved = {}
end

function M.markdown_modes()
  return M.enabled() and true or { "n", "c", "t" }
end

local function refresh_markdown()
  local renderer = package.loaded["render-markdown.state"]
  if not renderer or not renderer.config then
    return
  end
  renderer.config.render_modes = M.markdown_modes()
  renderer.cache = {}
end

function M.apply()
  local on = M.enabled()
  active = on
  local group = vim.api.nvim_create_augroup(group_name, { clear = true })
  vim.diagnostic.config({ update_in_insert = on })
  refresh_markdown()
  if not on then
    remove_keys()
    return vim.cmd.stopinsert()
  end
  add_keys()
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = group,
    callback = function()
      left_insert = vim.v.event.old_mode:sub(1, 1) == "i"
      queue()
    end,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
    group = group,
    callback = function()
      left_insert = false
      leave_if_locked()
      queue()
    end,
  })
  queue()
end

function M.toggle()
  local on = not M.enabled()
  require("darkmatter.state").set(setting, on)
  M.apply()
  vim.notify(
    on and "Files are always ready to type in. Use the menus or F1 for commands."
      or "Vim typing is back. Press i to type and Esc to stop."
  )
end

function M.setup()
  if M.enabled() then
    M.apply()
  end
end

return M
