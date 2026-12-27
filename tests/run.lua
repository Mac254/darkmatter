local state = require("lovince.state")
local catalog = require("lovince.catalog")
local extensions = require("lovince.extensions")
local themes = require("lovince.themes")
local menus = require("lovince.menus")

local original = { state.extensions_file, state.settings_file }
local results = { passed = 0, failed = {} }

local function test(name, body)
  state.extensions_file = vim.fn.tempname()
  state.settings_file = vim.fn.tempname()
  local ok, message = xpcall(body, debug.traceback)
  state.extensions_file, state.settings_file = original[1], original[2]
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
  themes.save("lovince-light")
  equal(themes.current(), "lovince-light")
  equal(vim.g.colors_name, "lovince-light")
end)

test("an unknown theme falls back to the default", function()
  state.set("theme", "does-not-exist")
  themes.load()
  equal(vim.g.colors_name, themes.default)
end)

test("invalid palettes are rejected", function()
  local ok, message = pcall(require("lovince.theme").load, "bad", { bg = "red" })
  assert(not ok and message:find("Theme colours missing"), message)
end)

test("text in the Lovince themes is readable", function()
  local function luminance(hex)
    local channels = {}
    for pair in hex:sub(2):gmatch("%x%x") do
      local value = tonumber(pair, 16) / 255
      channels[#channels + 1] = value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * channels[1] + 0.7152 * channels[2] + 0.0722 * channels[3]
  end
  for name, palette in pairs(require("lovince.palettes")) do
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
    local registered = vim.fn.menu_get("]Lovince" .. menu.label, "n")[1]
    equal(#registered.submenus, #menu.items)
  end
end)

test("files with the same name show their folder", function()
  local tabs = require("lovince.tabs")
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
  local toolbar = vim.api.nvim_eval_statusline(require("lovince.toolbar").render(), { use_tabline = true })
  for _, menu in ipairs(menus.items) do
    assert(toolbar.str:find(menu.label, 1, true), menu.label .. " missing from the toolbar")
  end
  local tabs = vim.api.nvim_eval_statusline(require("lovince.tabs").render(), { use_winbar = true })
  assert(tabs.str:find("Untitled", 1, true), tabs.str)
end)

test("user templates are valid Lua", function()
  for _, file in ipairs(require("lovince.user").files) do
    local path = vim.fn.stdpath("config") .. "/templates/" .. file.path:gsub("^lua/", "")
    assert(loadfile(path))
  end
end)

io.stdout:write(("\n%d passed, %d failed\n"):format(results.passed, #results.failed))
for _, failure in ipairs(results.failed) do
  io.stdout:write("FAIL " .. failure .. "\n")
end
vim.cmd(#results.failed == 0 and "qall!" or "cquit 1")
