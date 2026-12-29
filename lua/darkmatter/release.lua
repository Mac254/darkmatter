local state = require("darkmatter.state")

local M = {}

local config = vim.fn.stdpath("config")

function M.read()
  local file = io.open(config .. "/VERSION", "r")
  if not file then
    return "unknown"
  end
  local version = vim.trim(file:read("*l") or "")
  file:close()
  return version
end

function M.describe(described)
  local ahead, commit = described:match("^v[%d.]+%-(%d+)%-g(%x+)")
  if not ahead or ahead == "0" then
    return ""
  end
  return (" + %s newer change%s (%s)"):format(ahead, ahead == "1" and "" or "s", commit)
end

function M.about()
  local command = { "git", "-C", config, "describe", "--tags", "--long", "--match", "v*" }
  vim.system(command, { text = true }, function(result)
    vim.schedule(function()
      local extra = result.code == 0 and M.describe(vim.trim(result.stdout)) or ""
      vim.notify("Darkmatter " .. M.read() .. extra .. "\nNeovim " .. tostring(vim.version()))
    end)
  end)
end

function M.whats_new()
  vim.api.nvim_set_current_win(require("darkmatter.changes").editor_window())
  vim.cmd.edit({ args = { config .. "/CHANGELOG.md" }, magic = { file = false, bar = false } })
  vim.bo.modifiable = false
end

function M.announce()
  local version = M.read()
  local before = state.get("seen_version")
  if before == version then
    return false
  end
  state.set("seen_version", version)
  if not before then
    return false
  end
  vim.notify("Darkmatter " .. version .. " is ready.\nSee Help › What's New.")
  return true
end

function M.setup()
  if #vim.api.nvim_list_uis() > 0 then
    vim.defer_fn(M.announce, 1500)
  end
end

return M
