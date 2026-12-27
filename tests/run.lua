local state = require("darkmatter.state")
local catalog = require("darkmatter.catalog")
local extensions = require("darkmatter.extensions")
local themes = require("darkmatter.themes")
local menus = require("darkmatter.menus")

local original = { state.extensions_file, state.settings_file, state.projects_file, state.background_file }
local results = { passed = 0, failed = {} }

local function test(name, body)
  state.extensions_file = vim.fn.tempname()
  state.settings_file = vim.fn.tempname()
  state.projects_file = vim.fn.tempname()
  state.background_file = vim.fn.tempname()
  local ok, message = xpcall(body, debug.traceback)
  state.extensions_file, state.settings_file, state.projects_file, state.background_file = unpack(original)
  if ok then
    results.passed = results.passed + 1
  else
    results.failed[#results.failed + 1] = name .. "\n" .. message
  end
end

local function equal(actual, expected)
  assert(vim.deep_equal(actual, expected), "expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual))
end

test("every extension has a unique id and an existing module", function()
  local seen = {}
  for _, item in ipairs(catalog.items) do
    assert(not seen[item.id], "duplicate id " .. item.id)
    seen[item.id] = true
    local path = "lua/" .. item.module:gsub("%.", "/")
    local found = #vim.api.nvim_get_runtime_file(path .. ".lua", false)
      + #vim.api.nvim_get_runtime_file(path .. "/init.lua", false)
    assert(found > 0, "missing module " .. item.module)
  end
end)

test("extensions install and remove without touching others", function()
  local go, rust = catalog.find("go"), catalog.find("rust")
  extensions.set(go, true)
  extensions.set(rust, true)
  extensions.set(rust, true)
  equal(extensions.installed(), { [go.module] = true, [rust.module] = true })
  extensions.set(go, false)
  equal(extensions.installed(), { [rust.module] = true })
end)

test("a missing extension is suggested once", function()
  assert(extensions.suggest("go"), "first suggestion missing")
  equal(extensions.suggest("go"), nil)
  equal(extensions.suggest("unknown"), nil)
end)

test("an installed extension is not suggested", function()
  extensions.set(catalog.find("go"), true)
  equal(extensions.suggest("go"), nil)
end)

test("damaged state files fall back to empty", function()
  vim.fn.writefile({ "{ broken" }, state.settings_file)
  equal(state.read(state.settings_file), {})
end)

test("every theme loads", function()
  for _, item in ipairs(themes.items) do
    local id = item.id or item.name
    local ok, message = themes.apply(id)
    assert(ok, id .. ": " .. tostring(message))
    equal(vim.o.background, item.background)
    assert(vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg, id .. " has no text colour")
  end
end)

test("the chosen theme is saved", function()
  themes.save("darkmatter-light")
  equal(themes.current(), "darkmatter-light")
  equal(vim.g.colors_name, "darkmatter-light")
end)

test("an unknown theme falls back to the default", function()
  state.set("theme", "does-not-exist")
  themes.load()
  equal(vim.g.colors_name, themes.default)
end)

test("invalid palettes are rejected", function()
  local ok, message = pcall(require("darkmatter.theme").load, "bad", { bg = "red" })
  assert(not ok and message:find("Theme colours missing"), message)
end)

test("text in the Darkmatter themes is readable", function()
  local function luminance(hex)
    local channels = {}
    for pair in hex:sub(2):gmatch("%x%x") do
      local value = tonumber(pair, 16) / 255
      channels[#channels + 1] = value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * channels[1] + 0.7152 * channels[2] + 0.0722 * channels[3]
  end
  for name, palette in pairs(require("darkmatter.palettes")) do
    local colors = vim.tbl_extend("force", { fg = palette.fg, muted = palette.muted }, palette.syntax)
    for key, color in pairs(colors) do
      local a, b = luminance(color), luminance(palette.bg)
      local ratio = (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
      assert(ratio >= 4.5, ("%s %s contrast is %.2f"):format(name, key, ratio))
    end
  end
end)

test("every menu entry is registered", function()
  menus.setup()
  for _, menu in ipairs(menus.items) do
    local registered = vim.fn.menu_get("]Darkmatter" .. menu.label, "n")[1]
    equal(#registered.submenus, #menu.items)
  end
end)

test("files with the same name show their folder", function()
  local tabs = require("darkmatter.tabs")
  local first = vim.fn.bufadd("/tmp/one/index.ts")
  local second = vim.fn.bufadd("/tmp/two/index.ts")
  local other = vim.fn.bufadd("/tmp/two/main.ts")
  equal(tabs.labels({ first, second, other }), {
    [first] = "one/index.ts",
    [second] = "two/index.ts",
    [other] = "main.ts",
  })
end)

test("the toolbar and tabs render", function()
  local toolbar = vim.api.nvim_eval_statusline(require("darkmatter.toolbar").render(), { use_tabline = true })
  for _, menu in ipairs(menus.items) do
    assert(toolbar.str:find(menu.label, 1, true), menu.label .. " missing from the toolbar")
  end
  local tabs = vim.api.nvim_eval_statusline(require("darkmatter.tabs").render(), { use_winbar = true })
  assert(tabs.str:find("Untitled", 1, true), tabs.str)
end)

test("projects are remembered newest first without repeats", function()
  local projects = require("darkmatter.projects")
  local first, second = vim.fn.tempname(), vim.fn.tempname()
  vim.fn.mkdir(first)
  vim.fn.mkdir(second)
  local function paths()
    return vim.tbl_map(function(project)
      return project.path
    end, projects.list())
  end
  projects.remember(first)
  projects.remember(second)
  projects.remember(first .. "/")
  equal(paths(), { first, second })
  vim.fn.delete(second, "d")
  equal(paths(), { first })
  projects.forget(first)
  equal(paths(), {})
end)

test("the home folder is not a project", function()
  local projects = require("darkmatter.projects")
  projects.remember("~")
  equal(projects.list(), {})
end)

test("background settings are saved and removed", function()
  local background = require("darkmatter.background")
  local folder = vim.fn.tempname()
  vim.fn.mkdir(folder)
  for _, name in ipairs({ "a.png", "b.JPG", "notes.txt" }) do
    vim.fn.writefile({}, folder .. "/" .. name)
  end
  background.set({ folder = folder })
  equal(#background.images(), 2)
  background.next()
  equal(vim.fs.basename(background.settings().image), "a.png")
  background.next()
  equal(vim.fs.basename(background.settings().image), "b.JPG")
  background.next()
  equal(vim.fs.basename(background.settings().image), "a.png")
  background.set({ shuffle = true })
  equal(vim.fn.readfile(state.background_file)[4], folder)
  background.set(nil)
  equal(background.settings(), nil)
  equal(vim.fn.filereadable(state.background_file), 0)
end)

test("dividers are found between panels", function()
  local find = require("darkmatter.panels").find
  local boxes = {
    { window = 1, row = 1, column = 0, width = 30, height = 20 },
    { window = 2, row = 1, column = 31, width = 69, height = 20 },
    { window = 3, row = 22, column = 0, width = 100, height = 10 },
  }
  equal(find(boxes, 5, 30, 32), { direction = "vertical", windows = { 1 } })
  equal(find(boxes, 21, 50, 32), { direction = "horizontal", windows = { 1, 2 } })
  equal(find(boxes, 5, 10, 32), nil)
  equal(find(boxes, 25, 30, 32), nil)
  equal(find(boxes, 32, 50, 32), nil)
end)

test("line authors are shown until hidden", function()
  local authors = require("darkmatter.authors")
  equal(authors.enabled(), true)
  state.set("line_authors", false)
  equal(authors.enabled(), false)
end)

test("a dragged panel goes to the nearest side", function()
  local side_at = require("darkmatter.panels").side_at
  equal(side_at(0.05, 0.5), "left")
  equal(side_at(0.95, 0.5), "right")
  equal(side_at(0.5, 0.95), "bottom")
  equal(side_at(0.5, 0.02), "top")
  equal(side_at(0.5, 0.5), nil)
  equal(side_at(0.2, 0.9), "bottom")
end)

test("the claude panel is recognised by its command", function()
  local is_claude = require("darkmatter.panel_buttons").is_claude
  local buffer = vim.api.nvim_create_buf(false, true)
  for name, expected in pairs({
    ["term://~/code//12:/home/me/.local/bin/claude"] = true,
    ["term://~/code//12:claude --continue"] = true,
    ["term://~/claude//12:/usr/bin/zsh"] = false,
  }) do
    vim.api.nvim_buf_set_name(buffer, name)
    equal(is_claude(buffer), expected)
  end
  vim.api.nvim_buf_delete(buffer, { force = true })
end)

test("user templates are valid Lua", function()
  for _, file in ipairs(require("darkmatter.user").files) do
    local path = vim.fn.stdpath("config") .. "/templates/" .. file.path:gsub("^lua/", "")
    assert(loadfile(path))
  end
end)

io.stdout:write(("\n%d passed, %d failed\n"):format(results.passed, #results.failed))
for _, failure in ipairs(results.failed) do
  io.stdout:write("FAIL " .. failure .. "\n")
end
vim.cmd(#results.failed == 0 and "qall!" or "cquit 1")
