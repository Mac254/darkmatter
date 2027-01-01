local M = {}

local header = "%{%v:lua.require'darkmatter.panel_buttons'.render()%}"

local button_width = 3

local titles = { explorer = "Explorer", terminal = "Terminal", claude = "Claude" }

local tool_titles = {
  Outline = "Outline",
  dapui_scopes = "Variables",
  dapui_breakpoints = "Breakpoints",
  dapui_stacks = "Call Stack",
  dapui_watches = "Watch",
  dapui_console = "Program Terminal",
}

function M.tool_title(window)
  local filetype = vim.bo[vim.api.nvim_win_get_buf(window)].filetype
  if filetype ~= "trouble" then
    return tool_titles[filetype]
  end
  if (vim.w[window].trouble or {}).mode ~= "diagnostics" then
    return "Results"
  end
  local count = #vim.diagnostic.get()
  return "Problems · " .. (count == 0 and "none found" or count)
end

local function close_tool(window)
  local filetype = vim.bo[vim.api.nvim_win_get_buf(window)].filetype
  if vim.startswith(filetype, "dapui") then
    return require("darkmatter.debugging").close()
  end
  vim.api.nvim_win_close(window, true)
end

local function instance(buffer)
  return vim.iter(Snacks.terminal.list()):find(function(terminal)
    return terminal.buf == buffer
  end)
end

local function focus(window)
  if vim.api.nvim_win_is_valid(window) then
    vim.api.nvim_set_current_win(window)
    vim.cmd.startinsert()
  end
end

function M.is_claude(buffer)
  return vim.fs.basename(vim.api.nvim_buf_get_name(buffer):match("[^:]*$")):match("^claude") ~= nil
end

function M.is_blank(buffer)
  return vim.api.nvim_buf_is_valid(buffer)
    and not vim.iter(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)):any(function(line)
      return line:find("%S") ~= nil
    end)
end

function M.is_busy(buffer)
  if M.is_claude(buffer) then
    return true
  end
  local job = vim.b[buffer].terminal_job_id
  local ok, pid = pcall(vim.fn.jobpid, job)
  return ok and #vim.api.nvim_get_proc_children(pid) > 0
end

function M.render()
  local window = vim.api.nvim_get_current_win()
  local buffer = vim.api.nvim_get_current_buf()
  local tool = M.tool_title(window)
  if tool then
    return ("%%#DarkmatterTabActive# %s %%#DarkmatterTab#%%=%%%d@v:lua.DarkmatterPanelDismiss@ × %%X"):format(
      tool,
      window
    )
  end
  local kind = require("darkmatter.panels").kind_of(window) or (M.is_claude(buffer) and "claude" or "terminal")
  local zoomed = vim.w[window].darkmatter_zoom ~= nil
  local hovered = vim.w[window].darkmatter_hover
  local function button(action, label)
    local look = hovered == action and (action == "Close" and "%#DarkmatterPanelClose#" or "%#DarkmatterPanelHover#")
      or "%#DarkmatterTab#"
    return ("%s%%%d@v:lua.DarkmatterPanel%s@ %s %%X%%#DarkmatterTab#"):format(look, window, action, label)
  end
  if kind == "explorer" then
    local changes = vim.b[buffer].neo_tree_source == "git_status"
    local commit = require("darkmatter.commit")
    local badge = changes and commit.badge()
    return table.concat({
      "%#DarkmatterTabActive# ⠿ ",
      changes and "Changes" or titles[kind],
      badge and " · " .. badge or "",
      "%#DarkmatterTab#%=%#DarkmatterToolbar#",
      changes and commit.header(window, button_width) or "",
      "%#DarkmatterTab#",
      button("Minimize", "×"),
    })
  end
  local account = ""
  if M.is_claude(buffer) then
    local taken = vim.api.nvim_strwidth(" ⠿ " .. titles[kind] .. "  ") + 3 * button_width + 1
    local busy = require("darkmatter.busy")
    account = busy.is_waiting(buffer) and busy.icon() .. " Starting"
      or require("darkmatter.account").header(vim.api.nvim_win_get_width(window) - taken)
  end
  return table.concat({
    zoomed and "%#DarkmatterTabActive# " or "%#DarkmatterTabActive# ⠿ ",
    titles[kind],
    "%#DarkmatterTab#  ",
    account,
    "%=",
    button("Minimize", "−"),
    button("Maximize", zoomed and "❐" or "□"),
    button("Close", "×"),
  })
end

local function hover_at(mouse)
  local window = mouse.winid
  if window == 0 or not vim.api.nvim_win_is_valid(window) or vim.wo[window].winbar ~= header then
    return nil
  end
  local position = vim.api.nvim_win_get_position(window)
  if mouse.screenrow - 1 ~= position[1] then
    return window, nil
  end
  local from_right = position[2] + vim.api.nvim_win_get_width(window) - (mouse.screencol - 1)
  if M.tool_title(window) or require("darkmatter.panels").kind_of(window) == "explorer" then
    return window, from_right <= button_width and "Minimize" or nil
  end
  local index = math.ceil(from_right / button_width)
  return window, ({ "Close", "Maximize", "Minimize" })[index]
end

local hovering

function M.hover()
  local window, action = hover_at(vim.fn.getmousepos())
  local key = window and action and (window .. action) or nil
  if key == hovering then
    return
  end
  if hovering then
    for _, other in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[other].darkmatter_hover then
        vim.w[other].darkmatter_hover = nil
      end
    end
  end
  hovering = key
  if window and action then
    vim.w[window].darkmatter_hover = action
  end
  vim.cmd.redrawstatus({ bang = true })
end

local function origin_of(window)
  return vim.w[window].darkmatter_zoom or window
end

function M.maximize(window)
  local origin = vim.w[window].darkmatter_zoom
  if origin then
    vim.api.nvim_win_close(window, true)
    return focus(origin)
  end
  local zoom = vim.api.nvim_open_win(vim.api.nvim_win_get_buf(window), true, {
    relative = "editor",
    row = vim.o.showtabline == 0 and 0 or 1,
    col = 0,
    width = vim.o.columns,
    height = vim.o.lines - vim.o.cmdheight - (vim.o.showtabline == 0 and 0 or 1) - (vim.o.laststatus == 0 and 0 or 1),
    style = "minimal",
    border = "none",
    zindex = 40,
  })
  vim.w[zoom].darkmatter_zoom = window
  vim.wo[zoom][0].winbar = header
  vim.wo[zoom][0].winhighlight = "NormalFloat:Normal"
  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(window),
    once = true,
    callback = vim.schedule_wrap(function()
      if vim.api.nvim_win_is_valid(zoom) then
        vim.api.nvim_win_close(zoom, true)
      end
    end),
  })
  vim.cmd.startinsert()
end

function M.minimize(window)
  local origin = origin_of(window)
  local terminal = instance(vim.api.nvim_win_get_buf(window))
  if origin ~= window then
    vim.api.nvim_win_close(window, true)
  end
  if terminal then
    terminal:hide()
  elseif vim.api.nvim_win_is_valid(origin) then
    vim.api.nvim_win_close(origin, true)
  end
end

function M.close(window)
  local buffer = vim.api.nvim_win_get_buf(window)
  local function finish()
    if vim.api.nvim_buf_is_valid(buffer) then
      local ignored = vim.o.eventignore
      vim.opt.eventignore:append("TermClose")
      pcall(vim.api.nvim_buf_delete, buffer, { force = true })
      vim.o.eventignore = ignored
    end
  end
  if not M.is_busy(buffer) then
    return finish()
  end
  local prompt = M.is_claude(buffer) and "End this Claude session?" or "A program is still running. Stop it?"
  vim.ui.select({ "Close", "Cancel" }, { prompt = prompt }, function(choice)
    if choice == "Close" then
      finish()
    else
      focus(window)
    end
  end)
end

local function attach()
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local docked = vim.api.nvim_win_get_config(window).relative == ""
    local titled = docked and (require("darkmatter.panels").kind_of(window) or M.tool_title(window))
    if titled and vim.wo[window].winbar ~= header then
      vim.wo[window][0].winbar = header
    end
  end
end

local function resize_zoom()
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[window].darkmatter_zoom then
      vim.api.nvim_win_set_config(window, {
        width = vim.o.columns,
        height = vim.o.lines - vim.o.cmdheight - 2,
      })
    end
  end
end

function M.setup()
  local actions = { Minimize = M.minimize, Maximize = M.maximize, Close = M.close, Dismiss = close_tool }
  for name, action in pairs(actions) do
    _G["DarkmatterPanel" .. name] = function(window)
      require("darkmatter.panels").swallow_release()
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(window) then
          action(window)
        end
      end)
    end
  end
  local group = vim.api.nvim_create_augroup("darkmatter_panel_buttons", { clear = true })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType", "TermOpen", "WinEnter", "WinResized" }, {
    group = group,
    callback = vim.schedule_wrap(attach),
  })
  vim.schedule(attach)
  vim.api.nvim_create_autocmd("TermOpen", {
    group = group,
    callback = function(event)
      if M.is_claude(event.buf) then
        require("darkmatter.busy").wait(event.buf, 30000, function()
          return M.is_blank(event.buf)
        end)
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = resize_zoom })
  local function colors()
    local hover = vim.api.nvim_get_hl(0, { name = "CursorLine", link = false }).bg
    local danger = vim.api.nvim_get_hl(0, { name = "DiagnosticError", link = false }).fg
    local text = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg
    vim.api.nvim_set_hl(0, "DarkmatterPanelHover", { bg = hover, fg = text, bold = true })
    vim.api.nvim_set_hl(0, "DarkmatterPanelClose", { bg = danger, fg = 0xffffff, bold = true })
  end
  colors()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  local move = vim.keycode("<MouseMove>")
  vim.on_key(function(key)
    if key == move then
      vim.schedule(M.hover)
    end
  end, vim.api.nvim_create_namespace("darkmatter_panel_hover"))
end

return M
