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

local function tabs(which)
  return function()
    require("darkmatter.tabs").close_group(which)
  end
end

local function darkmatter(name)
  return function()
    require("darkmatter")[name]()
  end
end

local function code(name)
  return function()
    require("darkmatter.code")[name]()
  end
end

local function authors(name)
  return function()
    require("darkmatter.authors")[name]()
  end
end

local function extension(command, feature)
  return function()
    if vim.fn.exists(":" .. command:match("^%w+")) == 2 then
      return vim.cmd(command)
    end
    vim.notify("Install the " .. feature .. " extension first: :Darkmatter extensions", vim.log.levels.WARN)
  end
end

local function dap(name)
  return function()
    require("darkmatter").with_module("dap", "Debugger", function(module)
      module[name]()
    end)
  end
end

local function neotest(action)
  return function()
    require("darkmatter").with_module("neotest", "Test runner", action)
  end
end

local function git(name)
  return function()
    require("darkmatter.git")[name]()
  end
end

local function change(name)
  return function()
    require("darkmatter.git").change_action(name)()
  end
end

local function step(module, name, direction)
  return function()
    require("darkmatter." .. module)[name](direction)()
  end
end

local function reading(name)
  return function()
    require("darkmatter.reading")[name]()
  end
end

local function font_size(step)
  return function()
    require("darkmatter.fonts").resize(step)
  end
end

local function claude(command)
  return require("darkmatter.claude").command(command)
end

M.items = {
  {
    label = "File",
    about = "Open, save and quit.",
    items = {
      { "New File", cmd("enew"), "Ctrl+N", about = "Starts an empty file." },
      { "Open File", pick("smart"), "Ctrl+P", about = "Finds a file by typing part of its name." },
      {
        "Open Recent",
        function()
          Snacks.picker.recent({ filter = { cwd = true } })
        end,
        "Space f r",
        about = "Lists files you opened before in this project.",
      },
      { "Open Project", darkmatter("projects"), "Alt+P", about = "Switches to another project and its open files." },
      { "Open Folder", darkmatter("folder"), "Space f o", about = "Opens any folder as a project." },
      {
        "Project Trust",
        function()
          require("darkmatter.trust").change()
        end,
        about = "Chooses whether this project may run code here.",
      },
      { "Save", cmd("write"), "Ctrl+S", about = "Saves this file." },
      { "Save All", cmd("wall"), about = "Saves every changed file." },
      { "Close Others", tabs("others"), about = "Closes every file but this one." },
      { "Close Saved", tabs("saved"), about = "Closes every file with no unsaved changes." },
      { "Close All", tabs("all"), about = "Closes every file. Asks about unsaved ones." },
      { "Settings", darkmatter("settings"), "Space i s", about = "Opens your own settings files." },
      {
        "Reload Darkmatter",
        darkmatter("reload"),
        "Ctrl+Shift+R",
        about = "Restarts in this window and reopens your files.",
      },
      { "Quit", cmd("confirm qall"), "Space q q", about = "Closes Darkmatter. Asks about unsaved files." },
    },
  },
  {
    label = "Search",
    about = "Find text, files and definitions.",
    items = {
      { "Find in File", pick("lines"), "Ctrl+F", about = "Searches the open file." },
      { "Find in Workspace", pick("grep"), "Ctrl+Shift+F", about = "Searches every file in the project." },
      {
        "Find and Replace",
        extension("GrugFar", "search"),
        "Space s r",
        about = "Changes text across the project, with a preview.",
      },
      { "Go to Definition", code("definition"), "F12", about = "Jumps to where this name is defined." },
      { "Peek Definition", code("peek"), "Alt+F12", about = "Shows the definition without leaving this file." },
      { "Find Usages", code("usages"), "Shift+F12", about = "Lists every place this name is used." },
      { "Go to Symbol", pick("lsp_symbols"), "Ctrl+Shift+O", about = "Jumps to a function or variable in this file." },
      { "Command Palette", pick("commands"), "F1", about = "Finds any command by name." },
    },
  },
  {
    label = "View",
    about = "Panels, problems, themes and reading.",
    items = {
      { "Explorer", cmd("Neotree toggle"), "Ctrl+B", about = "Shows or hides the project files." },
      {
        "Outline",
        extension("Outline", "Symbol outline"),
        "Space c s",
        about = "Lists the functions and headings in this file.",
      },
      {
        "Code Map",
        function()
          require("darkmatter.map").open()
        end,
        "Alt+M",
        about = "Shows how the files in this project use each other.",
      },
      {
        "Code Map as Text",
        function()
          require("darkmatter.map").open_text()
        end,
        about = "Shows the map inside the editor.",
      },
      {
        "Map of This File",
        function()
          require("darkmatter.map").open_current()
        end,
        "Alt+Shift+M",
        about = "Shows what uses this file and what it uses.",
      },
      { "Problems", cmd("Trouble diagnostics toggle"), "Ctrl+Shift+M", about = "Lists the errors and warnings." },
      { "Next Problem", step("problems", "jump", 1), "F8", about = "Jumps to the next error and explains it." },
      {
        "Previous Problem",
        step("problems", "jump", -1),
        "Shift+F8",
        about = "Jumps to the error before and explains it.",
      },
      {
        "Markdown Reading View",
        reading("toggle"),
        "Space u m",
        about = "Switches between formatted and plain Markdown.",
      },
      {
        "Markdown Preview",
        reading("preview"),
        "Space c p",
        about = "Shows the formatted page, with diagrams and maths.",
      },
      {
        "App Preview",
        darkmatter("app"),
        "Space c w",
        about = "Runs your app and shows it beside the code.",
      },
      {
        "App Preview at an Address",
        darkmatter("app_address"),
        about = "Shows an app you already started.",
      },
      {
        "Live HTML Preview",
        function()
          require("darkmatter.html_preview").open()
        end,
        about = "Shows this HTML file, updating as you type.",
      },
      {
        "Fold Long Lines",
        function()
          require("darkmatter.scroll").toggle_fold()
        end,
        "Alt+Z",
        about = "Fits long lines to the panel, or stops doing so.",
      },
      {
        "Rules for This File",
        function()
          require("darkmatter.practices").show()
        end,
        about = "Shows which code rules and formatter this file follows.",
      },
      {
        "Default Code Rules",
        function()
          require("darkmatter.practices").toggle()
        end,
        about = "Checks projects that have no rules of their own.",
      },
      {
        "Hints and Usage Counts",
        function()
          require("darkmatter.annotations").toggle()
        end,
        about = "Shows or hides the grey notes beside your code.",
      },
      { "Notifications", pick("notifications"), "Space n", about = "Shows earlier messages." },
      {
        "Motion",
        function()
          require("darkmatter.motion").choose()
        end,
        about = "Sets each animation, or picks a preset.",
      },
      {
        "Menu Names",
        function()
          require("darkmatter.toolbar").toggle_menu_names()
        end,
        about = "Shows or hides File, Edit and the rest in the top bar.",
      },
      { "Reset Layout", darkmatter("layout"), about = "Puts every panel back in its first place." },
      {
        "Type Like VS Code",
        function()
          require("darkmatter.direct").toggle()
        end,
        "Space i v",
        about = "Keeps files ready to type in, or goes back to Vim.",
      },
      { "Themes", darkmatter("themes"), "Space i t", about = "Changes the colours, with a live preview." },
      {
        "Glass Look",
        function()
          require("darkmatter.look").toggle()
        end,
        about = "Switches between solid panels and frosted glass.",
      },
      { "Fonts", darkmatter("fonts"), "Space i f", about = "Chooses or downloads a font, with a live preview." },
      { "Bigger Font", font_size(1), "Ctrl+=", about = "Makes the text in the window bigger." },
      { "Smaller Font", font_size(-1), "Ctrl+-", about = "Makes the text in the window smaller." },
      { "Default Font Size", font_size(), "Ctrl+0", about = "Puts the text size back to normal." },
      { "Background Image", darkmatter("background"), "Space i b", about = "Chooses a wallpaper for the window." },
      { "Extensions", darkmatter("extensions"), "Ctrl+Shift+X", about = "Adds or removes languages and tools." },
    },
  },
  {
    label = "Git",
    about = "Compare, commit, push and history.",
    items = {
      {
        "Changes",
        cmd("Neotree focus git_status"),
        "Ctrl+Shift+G",
        about = "Lists the files you changed. Click one to compare.",
      },
      { "Compare", git("compare"), "Space g v", about = "Compares with a commit, branch, file or the clipboard." },
      { "Close Comparison", git("close_compare"), "Space g V", about = "Leaves the side-by-side view." },
      {
        "Changes in This File",
        function()
          require("darkmatter.changes").open()
        end,
        "Space g h c",
        about = "Shows the old and new file, who changed it and when.",
      },
      { "Next Change", step("git", "change", "next"), "F7", about = "Jumps to the next edited part of this file." },
      { "Previous Change", step("git", "change", "prev"), "Shift+F7", about = "Jumps to the edited part before." },
      {
        "Show This Change",
        function()
          require("darkmatter.changes").peek()
        end,
        "Space g h p",
        about = "Shows the old and new text here, and when.",
      },
      { "Stage This Change", change("stage_hunk"), "Space g h s", about = "Adds only this part to the next commit." },
      {
        "Undo This Change",
        change("reset_hunk"),
        "Space g h r",
        about = "Throws away your edits to this part of the file.",
      },
      { "Commit", git("commit"), "Space g c", about = "Saves your changes to Git with a message." },
      {
        "Commit This File",
        git("commit_file"),
        "Space g C",
        about = "Saves only the open file to Git with a message.",
      },
      { "Pull", git("pull"), "Space g P", about = "Gets new commits. Stops if the branches have split." },
      { "Push", git("push"), "Space g p", about = "Sends your commits to the server." },
      { "Switch Branch", pick("git_branches"), about = "Lists branches and moves to the one you pick." },
      { "New Branch", git("new_branch"), "Space g n", about = "Creates a branch and moves to it." },
      { "Put Changes Aside", git("shelve"), about = "Stores all changes, new files too, for later." },
      { "Bring Changes Back", git("unshelve"), about = "Restores the changes you put aside last." },
      {
        "File History",
        extension("DiffviewFileHistory %", "Diff viewer"),
        "Space g h f",
        about = "Shows each commit that changed this file.",
      },
      { "Commit Log", pick("git_log"), "Space g l", about = "Lists the commits of this project." },
      { "Who Wrote This Line", authors("line"), "Space g h b", about = "Shows the commit and author of this line." },
      { "Authors of This File", authors("file"), "Space g h B", about = "Shows the author beside every line." },
      {
        "Show or Hide Line Authors",
        authors("toggle"),
        "Space g h a",
        about = "Turns the author label at the line end on or off.",
      },
    },
  },
  {
    label = "Run",
    about = "Tasks, tests and debugging.",
    items = {
      {
        "Run Task",
        extension("OverseerRun", "Task runner"),
        "Space o o",
        about = "Runs a script such as a build or dev server.",
      },
      {
        "Run Nearest Test",
        neotest(function(module)
          module.run.run()
        end),
        "Space t r",
        about = "Runs the test at the cursor.",
      },
      {
        "Run Test File",
        neotest(function(module)
          module.run.run(vim.fn.expand("%"))
        end),
        "Space t t",
        about = "Runs every test in this file.",
      },
      { "Start Debugging", dap("continue"), "F5", about = "Starts the program, or continues after a pause." },
      {
        "Toggle Breakpoint",
        dap("toggle_breakpoint"),
        "F9",
        about = "Pauses the program at this line when debugging.",
      },
      { "Stop Debugging", dap("terminate"), "Shift+F5", about = "Ends the program being debugged." },
    },
  },
  {
    label = "Terminal",
    about = "Open and hide terminals.",
    items = {
      {
        "Toggle Terminal",
        function()
          require("darkmatter.terminal").toggle()
        end,
        "Ctrl+`",
        about = "Shows or hides the terminal. It keeps running.",
      },
      {
        "New Terminal",
        function()
          require("darkmatter.terminal").new()
        end,
        "Ctrl+Shift+`",
        about = "Opens one more terminal.",
      },
      {
        "Terminal on the Right",
        function()
          require("darkmatter.terminal").right()
        end,
        about = "Opens a terminal beside the code.",
      },
    },
  },
  {
    label = "Claude",
    about = "Chat, share code and review edits.",
    items = {
      { "Open or Close Claude", claude("ClaudeCode"), "Alt+C", about = "Shows or hides Claude. It keeps running." },
      {
        "Continue Last Chat",
        claude("ClaudeCode --continue"),
        "Space a C",
        about = "Opens Claude with the latest chat.",
      },
      { "Choose a Past Chat", claude("ClaudeCode --resume"), "Space a r", about = "Lists earlier chats to reopen." },
      { "Share This File", claude("ClaudeCodeAdd %"), "Space a b", about = "Gives Claude the open file." },
      { "Accept Change", claude("ClaudeCodeDiffAccept"), "Space a a", about = "Saves the edit Claude suggests." },
      { "Reject Change", claude("ClaudeCodeDiffDeny"), "Space a d", about = "Refuses the edit Claude suggests." },
      {
        "AI Instructions",
        function()
          require("darkmatter.instructions").review()
        end,
        about = "Lists files that tell AI tools what to do.",
      },
      {
        "Find Suspicious Text",
        function()
          require("darkmatter.hidden").show(vim.fs.normalize(vim.fn.getcwd()))
        end,
        about = "Finds hidden text and orders for AI tools.",
      },
    },
  },
  {
    label = "Help",
    about = "Shortcuts, manual and health.",
    items = {
      {
        "Take the Tour",
        function()
          require("darkmatter.app_ui").tour()
        end,
        about = "Walks you round the Darkmatter window.",
      },
      {
        "Window Guide",
        function()
          require("darkmatter.app_ui").open_guide("window")
        end,
        about = "Opens the guide to the Darkmatter window.",
      },
      {
        "Documentation",
        function()
          require("darkmatter.app_ui").open_guide("guide")
        end,
        about = "Opens every Darkmatter guide, with search.",
      },
      { "Keyboard Shortcuts", pick("keymaps"), "Space s k", about = "Searches every shortcut." },
      { "Help Pages", pick("help"), "Space s h", about = "Searches the Neovim manual." },
      { "Health Check", darkmatter("health"), "Space i h", about = "Checks that every tool is installed." },
      { "Check for Updates", darkmatter("update"), "Space i u", about = "Looks for a newer Darkmatter." },
      { "What's New", darkmatter("news"), about = "Lists what changed in each version." },
      { "About", darkmatter("about"), about = "Shows the version." },
    },
  },
}

local context_menu = {
  { "ni", "Go to Definition", "<Cmd>lua Snacks.picker.lsp_definitions()<CR>" },
  { "ni", "Peek Definition", "<Cmd>lua require('darkmatter.code').peek()<CR>" },
  { "ni", "Find Usages", "<Cmd>lua require('darkmatter.code').usages()<CR>" },
  { "ni", "Rename Symbol", "<Cmd>lua vim.lsp.buf.rename()<CR>" },
  { "niv", "Quick Fix", "<Cmd>lua vim.lsp.buf.code_action()<CR>" },
  { "niv", "Format", "<Cmd>lua LazyVim.format({ force = true })<CR>" },
  { "v", "Ask Claude", "<Cmd>lua require('darkmatter.claude').run('ClaudeCodeSend')<CR>" },
  { "v", "Cut", '"+d' },
  { "v", "Copy", '"+y' },
  { "nv", "Paste", '"+p' },
  { "i", "Paste", "<C-r><C-o>+" },
  { "n", "Select All", "ggVG" },
  { "i", "Select All", "<Esc>ggVG" },
}

local function escape(label)
  return (label:gsub("[\\ .|]", "\\%0"))
end

local function run(action)
  vim.schedule(function()
    local ok, message = pcall(action)
    if not ok then
      vim.notify(message, vim.log.levels.ERROR)
    end
  end)
end

local width = 58
local double_click = 500
local just_now = 300
local mouse_noise = {}
for _, name in ipairs({ "MouseMove", "LeftDrag", "LeftRelease", "2-LeftRelease", "3-LeftRelease", "4-LeftRelease" }) do
  mouse_noise[vim.keycode("<" .. name .. ">")] = true
end

function M.lines(menu)
  local lines = {}
  for _, item in ipairs(menu.items) do
    local shortcut = item[3] or ""
    lines[#lines + 1] = " " .. item[1] .. (" "):rep(width - 2 - #item[1] - #shortcut) .. shortcut .. " "
  end
  return lines
end

function M.popup(menu_index)
  local menu = M.items[menu_index]
  local count = #menu.items
  local origin = vim.api.nvim_get_current_win()
  local was_typing = vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
  local previous = vim.w[origin].darkmatter_menu
  local replaced = previous and origin
  if previous then
    if previous.index == menu_index then
      return
    end
    origin, was_typing = previous.origin, previous.typing
  end
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[buffer].bufhidden = "wipe"
  local column = 0
  for _, area in ipairs(require("darkmatter.toolbar").regions) do
    if area.menu == menu_index then
      column = area.first - 1
    end
  end
  local window = vim.api.nvim_open_win(buffer, true, {
    relative = "editor",
    row = 1,
    col = math.max(0, math.min(column, vim.o.columns - width - 2)),
    width = width,
    height = math.min(count, vim.o.lines - 5),
    style = "minimal",
    border = "rounded",
    zindex = 200,
  })
  vim.wo[window][0].scrolloff = 0
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, M.lines(menu))
  vim.bo[buffer].modifiable = false
  local space = vim.api.nvim_create_namespace("darkmatter_menu")
  for index, item in ipairs(menu.items) do
    if item[3] then
      vim.api.nvim_buf_set_extmark(buffer, space, index - 1, width - 1 - #item[3], {
        end_col = width - 1,
        hl_group = "Comment",
      })
    end
  end

  vim.cmd.stopinsert()
  vim.w[window].darkmatter_menu = { origin = origin, index = menu_index, typing = was_typing }
  if replaced and vim.api.nvim_win_is_valid(replaced) then
    vim.api.nvim_win_close(replaced, true)
  end
  local opened_at = vim.uv.now()
  local acted_at = -just_now
  local watcher = vim.api.nvim_create_namespace("darkmatter_menu_keys_" .. window)
  vim.on_key(function(key, typed)
    if not (mouse_noise[key] or mouse_noise[typed]) then
      acted_at = vim.uv.now()
    end
  end, watcher)
  vim.wo[window][0].cursorline = true
  vim.wo[window][0].wrap = false
  vim.wo[window][0].winhighlight = "CursorLine:PmenuSel"

  local function describe()
    local row = vim.api.nvim_win_get_cursor(window)[1]
    vim.api.nvim_win_set_config(window, {
      footer = { { " " .. menu.items[row].about .. " ", "DiagnosticInfo" } },
      footer_pos = "left",
    })
  end

  local function close(action)
    if not vim.api.nvim_win_is_valid(window) then
      return
    end
    vim.api.nvim_win_close(window, true)
    if vim.api.nvim_win_is_valid(origin) then
      vim.api.nvim_set_current_win(origin)
      if was_typing and not action then
        vim.cmd.startinsert()
      end
    end
    if action then
      vim.cmd.stopinsert()
      vim.schedule(function()
        run(action)
      end)
    end
  end

  local function choose()
    close(menu.items[vim.api.nvim_win_get_cursor(window)[1]][2])
  end

  local function point()
    local mouse = vim.fn.getmousepos()
    local over = mouse.winid == window and mouse.line >= 1 and mouse.line <= count
    if over then
      vim.api.nvim_win_set_cursor(window, { mouse.line, 0 })
    end
    return over, mouse.winid == window
  end

  local function move(by)
    return function()
      local row = vim.api.nvim_win_get_cursor(window)[1]
      vim.api.nvim_win_set_cursor(window, { (row - 1 + by) % count + 1, 0 })
    end
  end

  local function neighbour(by)
    return function()
      M.popup((menu_index - 1 + by) % #M.items + 1)
    end
  end

  local function click()
    local over, within = point()
    if over then
      require("darkmatter.panels").swallow_release()
      return choose()
    elseif within then
      return
    end
    local mouse = vim.fn.getmousepos()
    local label = mouse.screenrow == 1 and require("darkmatter.toolbar").menu_at(mouse.screencol)
    if label and label ~= menu_index then
      return M.popup(label)
    end
    if label then
      if vim.uv.now() - opened_at > double_click then
        require("darkmatter.panels").swallow_release()
        close()
      end
      return
    end
    close()
    vim.api.nvim_feedkeys(vim.keycode("<LeftMouse>"), "ni", false)
  end

  local keys = {
    ["<Esc>"] = close,
    q = close,
    ["<CR>"] = choose,
    ["<Space>"] = choose,
    ["<Down>"] = move(1),
    j = move(1),
    ["<Up>"] = move(-1),
    k = move(-1),
    ["<Right>"] = neighbour(1),
    l = neighbour(1),
    ["<Left>"] = neighbour(-1),
    h = neighbour(-1),
    ["<MouseMove>"] = point,
    ["<LeftMouse>"] = click,
    ["<2-LeftMouse>"] = click,
    ["<3-LeftMouse>"] = click,
    ["<4-LeftMouse>"] = click,
  }
  for key, action in pairs(keys) do
    vim.keymap.set("n", key, function()
      action()
    end, { buffer = buffer, nowait = true })
  end
  vim.api.nvim_create_autocmd("CursorMoved", { buffer = buffer, callback = describe })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buffer,
    once = true,
    callback = function()
      vim.on_key(nil, watcher)
    end,
  })
  local returns = 0
  vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buffer,
    callback = vim.schedule_wrap(function()
      local current = vim.api.nvim_get_current_win()
      if current == window or not vim.api.nvim_win_is_valid(window) then
        return
      end
      local chosen = vim.uv.now() - acted_at < just_now
      if chosen or returns == 5 or vim.api.nvim_win_get_config(current).relative ~= "" then
        return vim.api.nvim_win_close(window, true)
      end
      returns = returns + 1
      vim.api.nvim_set_current_win(window)
      vim.cmd.stopinsert()
    end),
  })
  describe()
end

function M.action(label, name)
  for _, menu in ipairs(M.items) do
    for _, item in ipairs(menu.items) do
      if menu.label == label and item[1] == name then
        return item[2]
      end
    end
  end
end

function M.better(query)
  local function named(item)
    return query ~= "" and item.name:lower():find(query, 1, true) ~= nil
  end
  return function(a, b)
    if named(a) ~= named(b) then
      return named(a)
    end
    if a.score ~= b.score then
      return a.score > b.score
    end
    return a.idx < b.idx
  end
end

function M.pick()
  local query = ""
  local items = {}
  for _, menu in ipairs(M.items) do
    for _, item in ipairs(menu.items) do
      items[#items + 1] = {
        name = item[1],
        menu = menu.label,
        about = item.about,
        shortcut = item[3] or "",
        action = item[2],
        text = table.concat({ item[1], menu.label, item.about, item[3] or "" }, " "),
      }
    end
  end
  local align = Snacks.picker.util.align
  Snacks.picker.pick({
    source = "darkmatter_actions",
    filter = {
      transform = function(_, filter)
        query = vim.trim(filter.pattern):lower()
      end,
    },
    title = "All Actions",
    items = items,
    layout = { preset = "vscode", layout = { width = 0.8, min_width = 100 } },
    sort = function(a, b)
      return M.better(query)(a, b)
    end,
    format = function(item)
      return {
        { align(item.name, 27), "Normal" },
        { align(item.menu, 10), "Special" },
        { align(item.shortcut, 14), "Title" },
        { item.about, "Comment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        run(item.action)
      end
    end,
  })
end

function M.setup()
  pcall(vim.api.nvim_del_augroup_by_name, "nvim.popupmenu")
  vim.cmd("silent! aunmenu PopUp")
  for _, item in ipairs(context_menu) do
    for mode in item[1]:gmatch(".") do
      vim.cmd(("%snoremenu PopUp.%s %s"):format(mode, escape(item[2]), item[3]))
    end
  end
end

return M
