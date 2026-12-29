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
      return {
        { active and "● " or "○ ", active and "DiagnosticOk" or "Comment" },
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

function M.suggest(filetype)
  local item = catalog.for_filetype(filetype)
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

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("darkmatter_suggestions", { clear = true }),
    callback = function(event)
      if vim.bo[event.buf].buftype == "" and #vim.api.nvim_list_uis() > 0 then
        M.suggest(event.match)
      end
    end,
  })
end

return M
