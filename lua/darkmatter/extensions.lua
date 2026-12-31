local catalog = require("darkmatter.catalog")
local state = require("darkmatter.state")

local M = {}

function M.installed()
  local modules = {}
  for _, module in ipairs(state.read(state.extensions_file).extras or {}) do
    modules[module] = true
  end
  return modules
end

function M.set(item, enabled)
  local stored = state.read(state.extensions_file)
  local modules = vim.tbl_filter(function(module)
    return module ~= item.module
  end, stored.extras or {})
  if enabled then
    modules[#modules + 1] = item.module
  end
  table.sort(modules)
  stored.extras = modules
  state.write(state.extensions_file, stored)
  if LazyVim and LazyVim.config.json.path == state.extensions_file then
    LazyVim.config.json.data.extras = modules
  end
end

function M.toggle(item)
  local enabled = not M.installed()[item.module]
  M.set(item, enabled)
  return enabled
end

local icons = {
  tailwind = { "\u{f13ff}", "MiniIconsCyan" },
  creative = { "\u{f01a7}", "MiniIconsPurple" },
  prettier = { "\u{f0284}", "MiniIconsAzure" },
  eslint = { "\u{f0c7a}", "MiniIconsPurple" },
  tests = { "\u{f0668}", "MiniIconsGreen" },
  vitest = { "\u{f0668}", "MiniIconsYellow" },
  debugger = { "\u{f188}", "MiniIconsRed" },
  refactoring = { "\u{f0ad}", "MiniIconsAzure" },
  tasks = { "\u{f0ae}", "MiniIconsGreen" },
  outline = { "\u{f0ca}", "MiniIconsBlue" },
  rename = { "\u{f044}", "MiniIconsYellow" },
  colors = { "\u{f03d8}", "MiniIconsOrange" },
  context = { "\u{f08d}", "MiniIconsCyan" },
  panels = { "\u{f0db}", "MiniIconsGrey" },
  harpoon = { "\u{f02e}", "MiniIconsRed" },
  diffview = { "\u{f440}", "MiniIconsGreen" },
  github = { "\u{f09b}", "MiniIconsGrey" },
  database = { "\u{f1c0}", "MiniIconsYellow" },
  rest = { "\u{f059f}", "MiniIconsBlue" },
  ["claude-code"] = { "\u{f075}", "MiniIconsOrange" },
  avante = { "\u{f06a9}", "MiniIconsPurple" },
  copilot = { "\u{f4b8}", "MiniIconsGrey" },
}

function M.icon(item)
  local own = icons[item.id]
  if own then
    return own[1], own[2]
  end
  local icon, color = require("mini.icons").get("filetype", item.ft and item.ft[1] or item.id)
  return icon, color
end

function M.pick()
  local before = M.installed()
  local installed = M.installed()
  local items = {}

  for _, entry in ipairs(catalog.items) do
    items[#items + 1] = {
      entry = entry,
      text = table.concat({ entry.name, entry.category, entry.about, entry.id }, " "),
    }
  end

  Snacks.picker.pick({
    source = "darkmatter_extensions",
    title = "Extensions: Enter to install or remove",
    items = items,
    layout = { preset = "vscode", layout = { width = 0.7, min_width = 90 } },
    sort = { fields = { "score:desc", "idx" } },
    format = function(item)
      local entry = item.entry
      local active = installed[entry.module]
      local icon, color = M.icon(entry)
      return {
        { active and "● " or "○ ", active and "DiagnosticOk" or "Comment" },
        { icon .. "  ", color },
        { Snacks.picker.util.align(entry.name, 28), active and "Title" or "Normal" },
        { Snacks.picker.util.align(entry.category, 15), "Special" },
        { entry.about, "Comment" },
      }
    end,
    confirm = function(picker, item)
      if item then
        M.toggle(item.entry)
        installed = M.installed()
        picker.list:update({ force = true })
      end
    end,
    on_close = function()
      if not vim.deep_equal(before, M.installed()) then
        vim.schedule(M.apply)
      end
    end,
  })
end

function M.apply()
  vim.ui.select({ "Apply now", "Apply on next start" }, { prompt = "Extensions changed" }, function(choice)
    if choice == "Apply now" then
      require("darkmatter.maintenance").sync()
    end
  end)
end

function M.offer(item)
  if not item or M.installed()[item.module] then
    return
  end
  local suggested = state.get("suggested") or {}
  if vim.tbl_contains(suggested, item.id) then
    return
  end
  suggested[#suggested + 1] = item.id
  state.set("suggested", suggested)
  vim.schedule(function()
    vim.ui.select({ "Add it", "Not now" }, {
      prompt = "Add " .. item.name .. " support, with suggestions, checks and formatting?",
    }, function(choice)
      if choice == "Add it" then
        M.set(item, true)
        require("darkmatter.maintenance").sync()
      end
    end)
  end)
  return item
end

function M.suggest(filetype)
  return M.offer(catalog.for_filetype(filetype))
end

M.project_checks = {
  tailwind = function(buffer)
    local tailwind = require("darkmatter.tailwind")
    return vim.tbl_contains(tailwind.filetypes, vim.bo[buffer].filetype)
      and tailwind.uses(vim.api.nvim_buf_get_name(buffer))
  end,
}

function M.suggest_for_project(buffer)
  for id, applies in pairs(M.project_checks) do
    if applies(buffer) then
      return M.offer(catalog.find(id))
    end
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("darkmatter_suggestions", { clear = true }),
    callback = function(event)
      if vim.bo[event.buf].buftype == "" and #vim.api.nvim_list_uis() > 0 then
        if not M.suggest(event.match) then
          M.suggest_for_project(event.buf)
        end
      end
    end,
  })
end

return M
