local M = {}

local waiting

local function buffers()
  return vim.tbl_filter(vim.api.nvim_buf_is_loaded, vim.api.nvim_list_bufs())
end

local function unsaved()
  return vim.tbl_filter(function(buffer)
    return vim.bo[buffer].modified and vim.bo[buffer].buftype == ""
  end, buffers())
end

local function has_files()
  return vim.iter(buffers()):any(function(buffer)
    return vim.bo[buffer].buflisted and vim.bo[buffer].buftype == "" and vim.api.nvim_buf_get_name(buffer) ~= ""
  end)
end

local function visible(buffer)
  return #vim.fn.win_findbuf(buffer) > 0
end

local function claude_folder()
  return vim.env.CLAUDE_CONFIG_DIR or vim.fs.normalize("~/.claude")
end

function M.chat(pid)
  local file = io.open(("%s/sessions/%d.json"):format(claude_folder(), pid))
  if not file then
    return { known = false }
  end
  local ok, details = pcall(vim.json.decode, file:read("*a"))
  file:close()
  local id = ok and type(details) == "table" and details.sessionId
  if type(id) ~= "string" or not id:match("^[%w-]+$") then
    return { known = false }
  end
  local saved = #vim.fn.glob(("%s/projects/*/%s.jsonl"):format(claude_folder(), id), true, true) > 0
  return {
    known = true,
    id = saved and id or nil,
    cwd = type(details.cwd) == "string" and details.cwd or nil,
    busy = type(details.status) == "string" and details.status ~= "idle",
  }
end

function M.claude_arguments(chat)
  if chat.id then
    return " --resume " .. chat.id
  end
  return chat.known and "" or " --continue"
end

local function process_of(buffer)
  local ok, pid = pcall(vim.fn.jobpid, vim.b[buffer].terminal_job_id)
  return ok and pid or nil
end

local function command_of(pid)
  local result = vim.system({ "ps", "-o", "args=", "-p", tostring(pid) }, { text = true }):wait(1000)
  local text = vim.trim(result.stdout or "")
  return text ~= "" and vim.fn.strcharpart(text, 0, 40) or "a command"
end

local function running()
  local buttons = require("darkmatter.panel_buttons")
  local found = { commands = {}, terminal = false }
  for _, buffer in ipairs(buffers()) do
    local pid = vim.bo[buffer].buftype == "terminal" and process_of(buffer)
    if pid and buttons.is_claude(buffer) then
      found.claude = M.chat(pid)
      found.claude.visible = visible(buffer)
    elseif pid then
      found.terminal = found.terminal or visible(buffer)
      for _, child in ipairs(vim.api.nvim_get_proc_children(pid)) do
        found.commands[#found.commands + 1] = command_of(child)
      end
    end
  end
  return found
end

function M.question(found)
  local parts = {}
  if #found.commands > 0 then
    parts[#parts + 1] = "This stops: " .. table.concat(found.commands, ", ") .. "."
  end
  if found.claude and found.claude.busy then
    parts[#parts + 1] = "Claude is still working."
  elseif found.claude then
    parts[#parts + 1] = "Your Claude chat reopens. Send any text you are still writing to it first."
  end
  return #parts > 0 and table.concat(parts, " ") or nil
end

local function close_comparisons()
  local git = require("darkmatter.git")
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    if vim.api.nvim_tabpage_is_valid(tab) and #vim.api.nvim_list_tabpages() > 1 then
      vim.api.nvim_set_current_tabpage(tab)
      pcall(git.close_compare)
    end
  end
end

local function current_file()
  local function file_in(window)
    local buffer = vim.api.nvim_win_get_buf(window)
    local name = vim.api.nvim_buf_get_name(buffer)
    if vim.bo[buffer].buftype == "" and name ~= "" and vim.api.nvim_win_get_config(window).relative == "" then
      return { path = name, cursor = vim.api.nvim_win_get_cursor(window) }
    end
  end
  return file_in(vim.api.nvim_get_current_win())
    or file_in(vim.fn.win_getid(vim.fn.winnr("#")))
    or vim.iter(vim.api.nvim_tabpage_list_wins(0)):map(file_in):next()
end

local function restart(found)
  close_comparisons()
  if vim.g.darkmatter_app == 1 and require("darkmatter.app_ui").relaunch() then
    return
  end
  local resume = vim.json.encode({
    path = vim.fn.getcwd(),
    files = has_files(),
    current = current_file(),
    claude = found.claude,
    terminal = found.terminal,
  })
  if package.loaded["noice"] then
    pcall(require("noice").disable)
  end
  local ignored = vim.o.eventignore
  vim.opt.eventignore:append({ "QuitPre", "ExitPre" })
  local ok, message = pcall(vim.cmd, ("restart! +qall! lua require('darkmatter.reload').resume(%q)"):format(resume))
  if ok then
    return
  end
  vim.o.eventignore = ignored
  if package.loaded["noice"] then
    pcall(require("noice").enable)
  end
  vim.notify("Darkmatter could not reload. Nothing was closed.\n" .. message, vim.log.levels.ERROR)
end

local function stop_waiting()
  if waiting then
    waiting:stop()
    waiting:close()
    waiting = nil
  end
end

local function wait_for_claude()
  local quiet = 0
  waiting = assert(vim.uv.new_timer())
  waiting:start(
    1000,
    1000,
    vim.schedule_wrap(function()
      if not waiting then
        return
      end
      local claude = running().claude
      quiet = claude and claude.busy and 0 or quiet + 1
      if quiet == 3 then
        stop_waiting()
        M.start()
      end
    end)
  )
  vim.notify("Darkmatter asks again when Claude finishes. Choose Reload again to stop waiting.")
end

local function choose(choices, prompt)
  local labels = vim.tbl_map(function(choice)
    return choice[1]
  end, choices)
  vim.ui.select(labels, { prompt = prompt }, function(_, index)
    local action = index and choices[index][2]
    if action then
      vim.schedule(action)
    end
  end)
end

local function confirm()
  local found = running()
  local question = M.question(found)
  local function go()
    restart(running())
  end
  if not question then
    return go()
  end
  if found.claude and found.claude.busy then
    return choose({ { "Wait for Claude", wait_for_claude }, { "Stop Claude and reload", go }, { "Cancel" } }, question)
  end
  choose({ { "Reload", go }, { "Cancel" } }, question)
end

function M.start()
  if vim.fn.exists(":restart") ~= 2 then
    return vim.notify("Close and reopen Darkmatter to reload it. Neovim 0.12 can do it in place.")
  end
  if waiting then
    stop_waiting()
    return vim.notify("Stopped waiting. Darkmatter will not reload.")
  end
  local files = unsaved()
  if #files == 0 then
    return confirm()
  end
  for _, buffer in ipairs(files) do
    if vim.api.nvim_buf_get_name(buffer) == "" then
      vim.cmd.sbuffer(buffer)
      return vim.notify("This new file has no name yet. Save it with :w name, then reload.", vim.log.levels.WARN)
    end
  end
  choose({
    {
      "Save all and reload",
      function()
        local ok, message = pcall(vim.cmd, "wall")
        if not ok then
          return vim.notify("Save these files first:\n" .. message, vim.log.levels.ERROR)
        end
        confirm()
      end,
    },
    { "Cancel" },
  }, #files == 1 and "1 file has unsaved changes" or #files .. " files have unsaved changes")
end

local function open_claude(chat)
  local here = vim.fn.getcwd()
  local moved = chat.cwd and chat.cwd ~= here and vim.fn.isdirectory(chat.cwd) == 1
  if moved then
    vim.fn.chdir(chat.cwd)
  end
  require("darkmatter.claude").run("ClaudeCode" .. M.claude_arguments(chat))
  if moved then
    vim.fn.chdir(here)
  end
end

local function show_file(file)
  if not file or vim.fn.filereadable(file.path) == 0 then
    return
  end
  local buffer = vim.fn.bufadd(file.path)
  local window = vim.fn.win_findbuf(buffer)[1]
  if window then
    vim.api.nvim_set_current_win(window)
  elseif vim.bo.buftype == "" then
    vim.cmd.buffer(buffer)
  end
  pcall(vim.api.nvim_win_set_cursor, 0, file.cursor)
end

function M.resume(text)
  if vim.g.darkmatter_app == 1 then
    return
  end
  local saved = vim.json.decode(text)
  vim.defer_fn(function()
    require("darkmatter.projects").resume(saved.path, saved.files)
    show_file(saved.current)
    local editor = vim.api.nvim_get_current_win()
    if saved.terminal then
      Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
    end
    if saved.claude then
      vim.api.nvim_set_current_win(editor)
      open_claude(saved.claude)
      if not saved.claude.visible then
        vim.defer_fn(function()
          require("darkmatter.claude").run("ClaudeCode")
        end, 300)
      end
    end
    vim.defer_fn(function()
      if vim.api.nvim_win_is_valid(editor) then
        vim.api.nvim_set_current_win(editor)
      end
    end, 200)
  end, 50)
end

return M
