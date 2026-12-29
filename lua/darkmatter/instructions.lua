local state = require("darkmatter.state")

local M = {}

local largest = 256 * 1024
local timer
local mentioned = {}
local asking = false

local names = {
  "CLAUDE.md",
  "CLAUDE.local.md",
  "AGENTS.md",
  "AGENT.md",
  "GEMINI.md",
  "copilot-instructions.md",
  ".mcp.json",
  ".cursorrules",
  ".windsurfrules",
  ".clinerules",
}
local folders = { ".claude", ".cursor/rules", ".github/instructions", ".windsurf/rules" }

local function store(root)
  return state.reviewed_folder .. "/" .. vim.fn.sha256(vim.uv.fs_realpath(root) or root) .. ".json"
end

local function read(path)
  local file = io.open(path, "rb")
  if not file then
    return
  end
  local text = file:read(largest + 1)
  file:close()
  return text or ""
end

function M.files(root)
  local found = {}
  local function add(path)
    local stat = vim.uv.fs_stat(path)
    if stat and stat.type == "file" then
      found[path] = true
    end
  end
  local command = { "rg", "--files", "--null", "--hidden", "--no-ignore", "--follow", "--no-messages" }
  for _, name in ipairs(names) do
    vim.list_extend(command, { "--iglob", "**/" .. name })
  end
  for _, name in ipairs(folders) do
    vim.list_extend(command, { "--glob", "**/" .. name .. "/**" })
  end
  for _, name in ipairs({ ".git", "node_modules", ".venv", "vendor", "target", "worktrees" }) do
    vim.list_extend(command, { "--glob", "!**/" .. name .. "/**" })
  end
  if vim.fn.executable("rg") == 1 then
    local listed = vim.system(command, { cwd = root, text = true, timeout = 10000 }):wait().stdout or ""
    for path in listed:gmatch("[^%z]+") do
      add(vim.fs.joinpath(root, path))
    end
  end
  local home = vim.fs.normalize(vim.uv.os_homedir())
  for parent in vim.fs.parents(root) do
    if parent == home or not vim.startswith(parent, home) then
      break
    end
    for _, name in ipairs({ "CLAUDE.md", "CLAUDE.local.md", "AGENTS.md", ".mcp.json" }) do
      add(vim.fs.joinpath(parent, name))
    end
  end
  local list = vim.tbl_keys(found)
  table.sort(list)
  return list
end

local function runs_commands(path, text)
  if path:find("%.mcp%.json$") then
    return true
  end
  return path:find("%.claude/settings[^/]*%.json$") ~= nil
    and (
        text:find('"hooks"')
        or text:find("bypassPermissions")
        or text:find('"command"')
        or text:find("enableAllProjectMcpServers")
      )
      ~= nil
end

function M.changes(root)
  local approved = state.read(store(root)).files or {}
  local result = {}
  for _, path in ipairs(M.files(root)) do
    local text = read(path) or ""
    local hash = vim.fn.sha256(text)
    local before = approved[path]
    if not before or before.hash ~= hash then
      result[#result + 1] = {
        path = path,
        hash = hash,
        text = text,
        before = before and before.text,
        label = (vim.fs.relpath(root, path) or vim.fn.fnamemodify(path, ":~"))
          .. (before and "  (changed)" or "  (new)"),
        commands = runs_commands(path, text),
        warnings = require("darkmatter.hidden").reasons(path),
        languages = path:find("%.json$") and {} or require("darkmatter.wording").languages(text),
      }
    end
  end
  return result
end

function M.approve(root, changes)
  local stored = state.read(store(root))
  stored.files = stored.files or {}
  for _, change in ipairs(changes) do
    stored.files[change.path] = { hash = change.hash, text = change.text }
  end
  for path in pairs(stored.files) do
    if not vim.uv.fs_stat(path) then
      stored.files[path] = nil
    end
  end
  if not next(stored.files) then
    stored.files = nil
  end
  state.write(store(root), stored)
  vim.uv.fs_chmod(store(root), tonumber("600", 8))
end

local function open(change)
  vim.cmd.tabnew()
  vim.cmd.edit({ args = { change.path }, magic = { file = false, bar = false } })
  if not change.before then
    return
  end
  local filetype = vim.bo.filetype
  vim.cmd.diffthis()
  vim.cmd("leftabove vnew")
  local buffer = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, vim.split(change.before, "\n", { plain = true }))
  vim.bo[buffer].buftype = "nofile"
  vim.bo[buffer].bufhidden = "wipe"
  vim.bo[buffer].filetype = filetype
  vim.bo[buffer].modifiable = false
  vim.wo.winbar = " What you allowed before"
  vim.cmd.diffthis()
  vim.cmd.wincmd("p")
end

local function look(changes)
  vim.ui.select(changes, {
    prompt = "Choose a file to read. Start Claude again when you are done",
    format_item = function(change)
      return change.label
        .. (change.commands and "  can run commands" or "")
        .. (#change.languages > 0 and "  partly in " .. table.concat(change.languages, ", ") or "")
        .. (#change.warnings > 0 and "  CHECK: " .. table.concat(change.warnings, ", ") or "")
    end,
  }, function(change)
    if change then
      open(change)
    end
  end)
end

function M.question(changes)
  local warned, commands, foreign = 0, 0, 0
  for _, change in ipairs(changes) do
    warned = warned + (#change.warnings > 0 and 1 or 0)
    foreign = foreign + (#change.languages > 0 and 1 or 0)
    commands = commands + (change.commands and 1 or 0)
  end
  local text = (#changes == 1 and "1 new or changed file tells" or #changes .. " new or changed files tell")
    .. " AI tools what to do"
  if commands > 0 then
    text = text .. ", " .. commands .. " can run commands"
  end
  if foreign > 0 then
    text = text .. ", " .. foreign .. " not all in English"
  end
  if warned > 0 then
    text = text .. ", " .. warned .. " with SUSPICIOUS TEXT"
  end
  return text
end

local function claude_running()
  local buttons = require("darkmatter.panel_buttons")
  return vim.iter(vim.api.nvim_list_bufs()):any(function(buffer)
    return vim.api.nvim_buf_is_loaded(buffer) and vim.bo[buffer].buftype == "terminal" and buttons.is_claude(buffer)
  end)
end

function M.before_claude(continue)
  if claude_running() then
    return continue()
  end
  local root = vim.fs.normalize(vim.fn.getcwd())
  local changes = M.changes(root)
  if #changes == 0 then
    return continue()
  end
  if asking then
    return
  end
  asking = true
  local choices = { "Read them first", "Allow them and start Claude", "Do not start Claude" }
  vim.ui.select(choices, { prompt = M.question(changes) }, function(choice)
    asking = false
    if choice == choices[1] then
      vim.schedule(function()
        look(changes)
      end)
    elseif choice == choices[2] then
      M.approve(root, changes)
      vim.schedule(continue)
    end
  end)
end

function M.review()
  local root = vim.fs.normalize(vim.fn.getcwd())
  local changes = M.changes(root)
  if #changes == 0 then
    return vim.notify("Nothing new tells AI tools what to do in this project.")
  end
  vim.ui.select({ "Read them", "Allow them" }, { prompt = M.question(changes) }, function(choice)
    if choice == "Read them" then
      vim.schedule(function()
        look(changes)
      end)
    elseif choice == "Allow them" then
      M.approve(root, changes)
    end
  end)
end

function M.watch()
  if not claude_running() then
    return
  end
  for _, change in ipairs(M.changes(vim.fs.normalize(vim.fn.getcwd()))) do
    if mentioned[change.path] ~= change.hash then
      mentioned[change.path] = change.hash
      vim.notify(
        change.label .. "\nThis file tells AI tools what to do. See it with Claude › AI Instructions.",
        vim.log.levels.WARN
      )
    end
  end
end

local guarded = false

function M.guard()
  if guarded then
    return
  end
  guarded = true
  local terminal = require("claudecode.terminal")
  for _, name in ipairs({ "open", "simple_toggle", "focus_toggle", "toggle", "ensure_visible", "toggle_open_no_focus" }) do
    local action = terminal[name]
    if action then
      terminal[name] = function(...)
        local given = vim.F.pack_len(...)
        M.before_claude(function()
          action(vim.F.unpack_len(given))
        end)
      end
    end
  end
end

function M.setup()
  if #vim.api.nvim_list_uis() > 0 and not timer then
    timer = assert(vim.uv.new_timer())
    timer:start(20000, 20000, vim.schedule_wrap(M.watch))
  end
end

return M
