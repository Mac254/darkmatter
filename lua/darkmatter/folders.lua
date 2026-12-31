local M = {}

local setting = "folder_icons"

M.kinds = {
  { id = "plain", label = "Plain", color = "Blue" },
  { id = "code", label = "Code", color = "Green", names = "src source sources app code" },
  {
    id = "components",
    label = "Components",
    color = "Cyan",
    names = "component components ui widgets elements blocks sections partials",
  },
  { id = "apps", label = "Apps", color = "Purple", names = "apps projects workspaces" },
  { id = "packages", label = "Packages", color = "Orange", names = "packages pkg vendor plugins extensions" },
  { id = "modules", label = "Modules", color = "Green", names = "node_modules modules module features feature" },
  {
    id = "tests",
    label = "Tests",
    color = "Green",
    names = "test tests __tests__ spec specs e2e cypress playwright mock mocks __mocks__ fixtures",
  },
  { id = "docs", label = "Documents", color = "Azure", names = "doc docs documentation content notes blog" },
  {
    id = "images",
    label = "Images and media",
    color = "Purple",
    names = "image images img imgs assets media icons photos videos video audio fonts",
  },
  { id = "styles", label = "Styles", color = "Azure", names = "style styles css scss sass theme themes" },
  { id = "server", label = "Server", color = "Orange", names = "server servers backend services service handlers" },
  { id = "api", label = "API", color = "Yellow", names = "api apis graphql endpoints controllers repositories" },
  {
    id = "config",
    label = "Settings",
    color = "Grey",
    names = "config configs configuration settings vscode idea husky env environments claude",
  },
  { id = "scripts", label = "Scripts", color = "Yellow", names = "script scripts bin cmd cli commands tasks" },
  { id = "pages", label = "Pages", color = "Orange", names = "page pages views view screens templates" },
  { id = "layouts", label = "Layouts", color = "Cyan", names = "layout layouts" },
  { id = "routes", label = "Routes", color = "Green", names = "route routes router routing navigation middleware" },
  { id = "public", label = "Public", color = "Azure", names = "public static www web site website" },
  {
    id = "security",
    label = "Security",
    color = "Red",
    names = "auth authentication security guards permissions policies secrets certs",
  },
  {
    id = "users",
    label = "People",
    color = "Purple",
    names = "user users account accounts profile profiles admin customer customers members crm hr team",
  },
  {
    id = "finance",
    label = "Money",
    color = "Yellow",
    names = "finance payment payments billing accounting checkout invoices orders",
  },
  {
    id = "database",
    label = "Database",
    color = "Yellow",
    names = "db database databases data migrations prisma drizzle seeds seeders models sql",
  },
  { id = "git", label = "Git", color = "Orange", names = "git github gitlab workflows" },
  { id = "build", label = "Build output", color = "Grey", names = "dist build out output target release nuxt next" },
  { id = "hooks", label = "Hooks", color = "Yellow", names = "hook hooks composable composables events actions" },
  { id = "tools", label = "Tools", color = "Grey", names = "tool tools util utils utilities helper helpers lib libs" },
  { id = "types", label = "Types", color = "Blue", names = "type types interfaces typings schema schemas" },
  { id = "languages", label = "Languages", color = "Cyan", names = "i18n locale locales lang langs languages" },
  { id = "state", label = "State", color = "Purple", names = "store stores state redux pinia context contexts" },
  { id = "ai", label = "AI", color = "Purple", names = "ai agent agents prompts skills llm" },
  { id = "charts", label = "Charts", color = "Cyan", names = "dashboard analytics insights reports charts stats" },
  {
    id = "messages",
    label = "Messages",
    color = "Green",
    names = "message messages messaging chat mail email emails notifications",
  },
  { id = "shared", label = "Shared", color = "Azure", names = "shared common core" },
  { id = "home", label = "Home", color = "Blue", names = "home" },
  { id = "star", label = "Star", color = "Yellow" },
  { id = "heart", label = "Heart", color = "Red" },
  { id = "flag", label = "Flag", color = "Red" },
  { id = "bell", label = "Bell", color = "Orange" },
}

local by_id, by_name = {}, {}
for _, kind in ipairs(M.kinds) do
  by_id[kind.id] = kind
  for name in (kind.names or ""):gmatch("%S+") do
    by_name[name] = kind
  end
end

local standard = { closed = "\u{f07b}", open = "\u{f07c}", empty = "\u{f114}", empty_open = "\u{f115}" }
local chosen
local codes

local function font_path()
  local home = vim.uv.os_homedir()
  if vim.fn.has("mac") == 1 then
    return home .. "/Library/Fonts/DarkmatterIcons.ttf"
  end
  return (vim.env.XDG_DATA_HOME or home .. "/.local/share") .. "/fonts/darkmatter/DarkmatterIcons.ttf"
end

function M.has_font()
  if vim.g.darkmatter_icons ~= nil then
    return vim.g.darkmatter_icons == true
  end
  return (vim.g.neovide ~= nil or vim.g.darkmatter_window ~= nil) and vim.uv.fs_stat(font_path()) ~= nil
end

local function custom()
  if codes == nil then
    codes = M.has_font() and require("darkmatter.state").read(vim.fn.stdpath("config") .. "/assets/icons/icons.json")
    codes = codes and next(codes) and codes or false
  end
  return codes
end

function M.normalize(name)
  return (name:lower():gsub("^[%._@]+", ""):gsub("[_/]+$", ""))
end

function M.kind(name)
  chosen = chosen or require("darkmatter.state").get(setting) or {}
  local plain = M.normalize(name)
  return by_id[chosen[plain]] or by_name[name:lower()] or by_name[plain] or by_id.plain
end

function M.draw(kind, open, empty)
  local glyphs = custom()
  local highlight = kind.color == "Grey" and "DarkmatterMutedIcon" or "MiniIcons" .. kind.color
  if not glyphs then
    return standard[(empty and "empty" .. (open and "_open" or "")) or (open and "open" or "closed")], highlight
  end
  local id = empty and kind.id == "plain" and "empty" or kind.id
  return vim.fn.nr2char(glyphs[open and id .. "_open" or id]), highlight
end

function M.icon(name, open, empty)
  return M.draw(M.kind(name), open, empty)
end

function M.provider(icon, node)
  if node.type == "directory" then
    local empty = node.loaded and not node:has_children()
    icon.text, icon.highlight = M.icon(node.name, node:is_expanded(), empty)
  elseif node.type == "file" or node.type == "terminal" then
    local ok, icons = pcall(require, "nvim-web-devicons")
    if ok then
      local text, highlight = icons.get_icon(node.type == "terminal" and "terminal" or node.name)
      icon.text = text or icon.text
      icon.highlight = highlight or icon.highlight
    end
  end
  icon.text = icon.text .. " "
  return icon
end

local function strong(group)
  local name = "DarkmatterFolder" .. group
  if vim.fn.hlexists(name) == 0 or vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = name })) then
    local color = vim.api.nvim_get_hl(0, { name = group, link = false })
    color.bold = true
    vim.api.nvim_set_hl(0, name, color)
  end
  return name
end

function M.name(config, node, state)
  local result = require("neo-tree.sources.common.components").name(config, node, state)
  if node.type == "directory" and node:get_depth() == 1 then
    result.text = vim.fs.basename(node.path)
    result.highlight = "NeoTreeDirectoryName"
  elseif node.type == "directory" and result.highlight then
    result.highlight = strong(result.highlight)
  end
  return result
end

local function mix(from, to, amount)
  local result = 0
  for shift = 16, 0, -8 do
    local first = bit.band(bit.rshift(from, shift), 0xff)
    local last = bit.band(bit.rshift(to, shift), 0xff)
    result = bit.bor(result, bit.lshift(math.floor(first + (last - first) * amount + 0.5), shift))
  end
  return result
end

local function colors()
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local text = normal.fg or (vim.o.background == "light" and 0x202020 or 0xe0e0e0)
  local base = normal.bg or (vim.o.background == "light" and 0xffffff or 0)
  vim.api.nvim_set_hl(0, "NeoTreeDirectoryName", { fg = text, bold = true })
  vim.api.nvim_set_hl(0, "NeoTreeFileName", { fg = mix(text, base, 0.22) })
  vim.api.nvim_set_hl(0, "DarkmatterMutedIcon", { fg = mix(text, base, 0.35) })
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    if name:find("^DarkmatterFolder") then
      vim.api.nvim_set_hl(0, name, {})
    end
  end
end

local function share_with_pickers()
  local icons = package.loaded["mini.icons"]
  if not icons then
    return
  end
  local config = icons.config or {}
  icons.setup(vim.tbl_deep_extend("force", config, M.picker_icons()))
end

function M.picker_icons()
  local directory = {}
  local function add(name)
    local glyph, highlight = M.icon(name)
    directory[name] = { glyph = glyph, hl = highlight }
  end
  for name in pairs(by_name) do
    add(name)
    add("." .. name)
  end
  for name in pairs(chosen or {}) do
    add(name)
  end
  local glyph, highlight = M.icon("")
  return { directory = directory, default = { directory = { glyph = glyph, hl = highlight } } }
end

function M.choose(name, id)
  local state = require("darkmatter.state")
  local all = state.get(setting) or {}
  all[M.normalize(name)] = id
  state.set(setting, next(all) and all or nil)
  chosen = nil
  M.kind(name)
  share_with_pickers()
  if package.loaded["neo-tree"] then
    for _, source in ipairs({ "filesystem", "git_status" }) do
      require("neo-tree.sources.manager").redraw(source)
    end
  end
end

function M.pick(name)
  local items = { { label = "Automatic", automatic = true } }
  vim.list_extend(items, M.kinds)
  vim.ui.select(items, {
    prompt = "Icon for every “" .. name .. "” folder",
    format_item = function(item, chunks)
      if item.automatic then
        return chunks and { { "   " .. item.label } } or item.label
      end
      local glyph, highlight = M.draw(item)
      if chunks then
        return { { glyph .. "  ", highlight }, { item.label } }
      end
      return glyph .. "  " .. item.label
    end,
  }, function(item)
    if item then
      M.choose(name, not item.automatic and item.id or nil)
    end
  end)
end

local tree

local actions = {
  open = "open",
  add = "add",
  add_directory = "add_directory",
  rename = "rename",
  cut = "cut_to_clipboard",
  copy = "copy_to_clipboard",
  paste = "paste_from_clipboard",
  delete = "delete",
}

local function run(action)
  local node = tree and tree.tree and tree.tree:get_node()
  if not node then
    return
  end
  if action == "compare" then
    return require("darkmatter.changes").open(node.path)
  end
  if action == "map" then
    return require("darkmatter.map").open(node.path)
  end
  if action == "commit" then
    return require("darkmatter.commit").start(node.path)
  end
  if action == "stage" or action == "unstage" then
    return require("darkmatter.commit")[action](node.path)
  end
  if action == "icon" then
    return M.pick(node.name)
  end
  if action == "path" then
    vim.fn.setreg("+", node.path)
    return vim.notify("Copied " .. node.path)
  end
  tree.config = {}
  require("neo-tree.sources.filesystem.commands")[actions[action]](tree)
end

local function when_idle(action, attempts)
  attempts = attempts or 20
  if attempts == 0 or vim.api.nvim_get_mode().mode:sub(1, 1) == "n" then
    return action()
  end
  vim.cmd.stopinsert()
  vim.defer_fn(function()
    when_idle(action, attempts - 1)
  end, 10)
end

function M.run(action)
  vim.schedule(function()
    when_idle(function()
      run(action)
    end)
  end)
end

M.menus = {
  filesystem = { directory = "DarkmatterFolder", file = "DarkmatterFile" },
  git_status = { directory = "DarkmatterChangedFolder", file = "DarkmatterChange" },
}

local function under_mouse()
  local window = vim.fn.getmousepos().winid
  if window == 0 or not vim.api.nvim_win_is_valid(window) then
    return
  end
  local buffer = vim.api.nvim_win_get_buf(window)
  if vim.bo[buffer].filetype == "neo-tree" and M.menus[vim.b[buffer].neo_tree_source] then
    return window
  end
end

function M.context(window)
  if not vim.api.nvim_win_is_valid(window) then
    return
  end
  local state = require("neo-tree.sources.manager").get_state_for_window(window)
  local line = vim.fn.getmousepos().line
  if not state or not state.tree or line == 0 then
    return
  end
  vim.api.nvim_set_current_win(window)
  vim.api.nvim_win_set_cursor(window, { line, 0 })
  local node = state.tree:get_node()
  if not node or (node.type ~= "directory" and node.type ~= "file") then
    return
  end
  tree = state
  local menu = M.menus[state.name][node.type]
  when_idle(function()
    vim.cmd("popup! " .. menu)
  end)
end

local entries = {
  { "Open", "open" },
  { "New File", "add" },
  { "New Folder", "add_directory" },
  { "Rename", "rename" },
  { "Cut", "cut" },
  { "Copy", "copy" },
  { "Paste", "paste" },
  { "Delete", "delete" },
  { "Copy Path", "path" },
  { "Show on Code Map", "map", file_only = true },
  { "Change Icon", "icon", folder_only = true },
}

local change_entries = {
  { "Show Changes", "compare", file_only = true },
  { "Commit This", "commit" },
  { "Add to Next Commit", "stage" },
  { "Leave Out of Next Commit", "unstage" },
  { "Copy Path", "path" },
}

local function shown(entry, kind)
  return not (entry.folder_only and kind == "file" or entry.file_only and kind == "directory")
end

function M.setup()
  if (vim.g.neovide or vim.g.darkmatter_window) and M.has_font() then
    vim.opt.guifont = vim.o.guifont:gsub(":", ",Darkmatter Icons:", 1)
  end
  for source, menus in pairs(M.menus) do
    for kind, menu in pairs(menus) do
      for _, entry in ipairs(source == "git_status" and change_entries or entries) do
        if shown(entry, kind) then
          local label = entry[1]:gsub(" ", "\\ ")
          for _, mode in ipairs({ "n", "i", "v" }) do
            vim.cmd(
              ("%snoremenu %s.%s <Cmd>lua require('darkmatter.folders').run('%s')<CR>"):format(
                mode,
                menu,
                label,
                entry[2]
              )
            )
          end
        end
      end
    end
  end
  vim.keymap.set({ "n", "i", "v" }, "<RightMouse>", function()
    local window = under_mouse()
    if not window then
      return "<RightMouse>"
    end
    vim.schedule(function()
      M.context(window)
    end)
    return ""
  end, { expr = true, desc = "Menu" })
  colors()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("darkmatter_folders", { clear = true }),
    callback = colors,
  })
end

return M
