local M = {}

local config = vim.fn.stdpath("config")

M.files = {
  { name = "options", label = "Options", path = "lua/user/options.lua" },
  { name = "keymaps", label = "Keyboard shortcuts", path = "lua/user/keymaps.lua" },
  { name = "plugins", label = "Plugins", path = "lua/user/plugins/init.lua" },
}

function M.load(name)
  if not vim.uv.fs_stat(config .. "/lua/user/" .. name .. ".lua") then
    return
  end
  local ok, message = pcall(require, "user." .. name)
  if not ok then
    vim.schedule(function()
      vim.notify("lua/user/" .. name .. ".lua failed to load:\n" .. message, vim.log.levels.ERROR)
    end)
  end
end

function M.open(file)
  local target = config .. "/" .. file.path
  if not vim.uv.fs_stat(target) then
    vim.fn.mkdir(vim.fs.dirname(target), "p")
    assert(vim.uv.fs_copyfile(config .. "/templates/" .. file.path:gsub("^lua/", ""), target))
  end
  vim.cmd.edit(vim.fn.fnameescape(target))
end

function M.pick()
  vim.ui.select(M.files, {
    prompt = "Settings",
    format_item = function(file)
      return file.label
    end,
  }, function(file)
    if file then
      M.open(file)
    end
  end)
end

return M
