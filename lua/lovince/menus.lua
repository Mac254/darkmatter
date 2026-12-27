local M = {}

local function cmd(command)
  return function()
    vim.cmd(command)
  end
end

local function pick(name)
  return function()
    Snacks.picker[name]()
  end
end

local function lovince(name)
  return function()
    require("lovince")[name]()
  end
end

local function extension(command, feature)
  return function()
    if vim.fn.exists(":" .. command:match("^%w+")) == 2 then
      return vim.cmd(command)
    end
    vim.notify("Install the " .. feature .. " extension first: :Lovince extensions", vim.log.levels.WARN)
  end
end

local function dap(name)
  return function()
    require("lovince").with_module("dap", "Debugger", function(module)
      module[name]()
    end)
  end
end

local function neotest(action)
  return function()
    require("lovince").with_module("neotest", "Test runner", action)
  end
end

local function claude(command)
  return require("lovince.claude").command(command)
end

M.items = {
  {
    label = "File",
    items = {
      { "New File", cmd("enew"), "Ctrl+N" },
      { "Open File", pick("smart"), "Ctrl+P" },
      { "Open Recent", pick("recent"), "Space f r" },
      { "Open Project", pick("projects"), "Space f p" },
      { "Save", cmd("write"), "Ctrl+S" },
      { "Save All", cmd("wall") },
      { "Settings", lovince("settings"), "Space i s" },
      { "Quit", cmd("confirm qall"), "Space q q" },
    },
  },
  {
    label = "Search",
    items = {
      { "Find in File", pick("lines"), "Ctrl+F" },
      { "Find in Workspace", pick("grep"), "Ctrl+Shift+F" },
      { "Find and Replace", extension("GrugFar", "search"), "Space s r" },
      { "Go to Symbol", pick("lsp_symbols"), "Ctrl+Shift+O" },
      { "Command Palette", pick("commands"), "F1" },
    },
  },
  {
    label = "View",
    items = {
      { "Explorer", cmd("Neotree toggle"), "Ctrl+B" },
      { "Outline", extension("Outline", "Symbol outline"), "Space c s" },
      { "Problems", cmd("Trouble diagnostics toggle"), "Ctrl+Shift+M" },
      { "Notifications", pick("notifications"), "Space n" },
      { "Themes", lovince("themes"), "Space i t" },
      { "Extensions", lovince("extensions"), "Ctrl+Shift+X" },
    },
  },
  {
    label = "Git",
    items = {
      { "Changes", cmd("Neotree focus git_status"), "Ctrl+Shift+G" },
      { "Compare Changes", extension("DiffviewOpen", "Diff viewer"), "Space g v" },
      { "File History", extension("DiffviewFileHistory %", "Diff viewer"), "Space g h f" },
      { "Branches", pick("git_branches") },
      { "Commit Log", pick("git_log"), "Space g l" },
    },
  },
  {
    label = "Run",
    items = {
      { "Run Task", extension("OverseerRun", "Task runner"), "Space o o" },
      { "Run Nearest Test", neotest(function(module)
        module.run.run()
      end), "Space t r" },
      { "Run Test File", neotest(function(module)
        module.run.run(vim.fn.expand("%"))
      end), "Space t t" },
      { "Start Debugging", dap("continue"), "F5" },
      { "Toggle Breakpoint", dap("toggle_breakpoint"), "F9" },
      { "Stop Debugging", dap("terminate"), "Shift+F5" },
    },
  },
  {
    label = "Terminal",
    items = {
      {
        "Toggle Terminal",
        function()
          Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
        end,
        "Ctrl+`",
      },
      {
        "New Terminal",
        function()
          Snacks.terminal.open()
        end,
      },
      {
        "Terminal on the Right",
        function()
          Snacks.terminal.open(nil, { win = { position = "right", width = 0.4 } })
        end,
      },
    },
  },
  {
    label = "Claude",
    items = {
      { "Open or Close Claude", claude("ClaudeCode"), "Alt+C" },
      { "Continue Last Chat", claude("ClaudeCode --continue"), "Space a C" },
      { "Choose a Past Chat", claude("ClaudeCode --resume"), "Space a r" },
      { "Share This File", claude("ClaudeCodeAdd %"), "Space a b" },
      { "Accept Change", claude("ClaudeCodeDiffAccept"), "Space a a" },
      { "Reject Change", claude("ClaudeCodeDiffDeny"), "Space a d" },
    },
  },
  {
    label = "Help",
    items = {
      { "Keyboard Shortcuts", pick("keymaps"), "Space s k" },
      { "Help Pages", pick("help"), "Space s h" },
      { "Health Check", lovince("health"), "Space i h" },
      { "Check for Updates", lovince("update"), "Space i u" },
      { "About", lovince("about") },
    },
  },
}

local context_menu = {
  { "n", "Go to Definition", "<Cmd>lua Snacks.picker.lsp_definitions()<CR>" },
  { "n", "Find References", "<Cmd>lua Snacks.picker.lsp_references()<CR>" },
  { "n", "Rename Symbol", "<Cmd>lua vim.lsp.buf.rename()<CR>" },
  { "nv", "Quick Fix", "<Cmd>lua vim.lsp.buf.code_action()<CR>" },
  { "nv", "Format", "<Cmd>lua LazyVim.format({ force = true })<CR>" },
  { "v", "Ask Claude", "<Cmd>lua require('lovince.claude').run('ClaudeCodeSend')<CR>" },
  { "v", "Cut", '"+d' },
  { "v", "Copy", '"+y' },
  { "nv", "Paste", '"+p' },
  { "n", "Select All", "ggVG" },
}

local function escape(label)
  return (label:gsub("[\\ .|]", "\\%0"))
end

function M.run(menu_index, item_index)
  local action = M.items[menu_index].items[item_index][2]
  vim.schedule(function()
    local ok, message = pcall(action)
    if not ok then
      vim.notify(message, vim.log.levels.ERROR)
    end
  end)
end

function M.popup(menu_index)
  vim.cmd("popup! ]Lovince" .. M.items[menu_index].label)
end

function M.pick()
  local entries = {}
  for menu_index, menu in ipairs(M.items) do
    for item_index, item in ipairs(menu.items) do
      entries[#entries + 1] = {
        label = menu.label .. " › " .. item[1] .. (item[3] and "  (" .. item[3] .. ")" or ""),
        menu = menu_index,
        item = item_index,
      }
    end
  end
  vim.ui.select(entries, {
    prompt = "Menu",
    format_item = function(entry)
      return entry.label
    end,
  }, function(entry)
    if entry then
      M.run(entry.menu, entry.item)
    end
  end)
end

function M.setup()
  for menu_index, menu in ipairs(M.items) do
    local root = "]Lovince" .. menu.label
    pcall(vim.cmd, "silent! aunmenu " .. root)
    for item_index, item in ipairs(menu.items) do
      local shortcut = item[3] and "<Tab>" .. escape(item[3]) or ""
      local run = ("<Cmd>lua require('lovince.menus').run(%d, %d)<CR>"):format(menu_index, item_index)
      vim.cmd(("anoremenu %s.%s%s %s"):format(root, escape(item[1]), shortcut, run))
    end
  end

  pcall(vim.api.nvim_del_augroup_by_name, "nvim.popupmenu")
  vim.cmd("silent! aunmenu PopUp")
  for _, item in ipairs(context_menu) do
    for mode in item[1]:gmatch(".") do
      vim.cmd(("%snoremenu PopUp.%s %s"):format(mode, escape(item[2]), item[3]))
    end
  end
end

return M
