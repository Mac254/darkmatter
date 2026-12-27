local M = {}

local health = vim.health

local required = {
  { "git", "downloads plugins and updates" },
  { "curl", "downloads language tools" },
  { "tar", "unpacks language tools" },
  { "rg", "searches the workspace" },
}

local recommended = {
  { "node", "runs most web language servers" },
  { "npm", "installs web language servers" },
  { "unzip", "unpacks some language tools" },
  { "claude", "powers the Claude Code extension" },
  { "lazygit", "adds a full Git interface" },
}

local function first_executable(names)
  for _, name in ipairs(names) do
    if vim.fn.executable(name) == 1 then
      return name
    end
  end
end

function M.check()
  local darkmatter = require("darkmatter")
  local state = require("darkmatter.state")

  health.start(darkmatter.name .. " " .. darkmatter.version)
  if vim.fn.has("nvim-0.11.2") == 1 then
    health.ok("Neovim " .. tostring(vim.version()))
  else
    health.error("Neovim 0.11.2 or newer is required")
  end
  for _, tool in ipairs(required) do
    if vim.fn.executable(tool[1]) == 1 then
      health.ok(tool[1] .. " found")
    else
      health.error(tool[1] .. " is missing: it " .. tool[2])
    end
  end
  for _, tool in ipairs(recommended) do
    if vim.fn.executable(tool[1]) == 1 then
      health.ok(tool[1] .. " found")
    else
      health.warn(tool[1] .. " is missing: it " .. tool[2])
    end
  end
  if first_executable({ "fd", "fdfind" }) then
    health.ok("fd found")
  else
    health.warn("fd is missing: it makes finding files faster")
  end
  if first_executable({ "cc", "gcc", "clang" }) then
    health.ok("C compiler found")
  else
    health.error("A C compiler is missing: it builds syntax highlighting")
  end

  health.start("Extensions")
  local installed = require("darkmatter.extensions").installed()
  for _, item in ipairs(require("darkmatter.catalog").items) do
    if installed[item.module] then
      health.ok(item.name)
    end
  end

  health.start("Files")
  health.info("Settings: " .. vim.fn.stdpath("config") .. "/lua/user")
  health.info("Data: " .. vim.fn.stdpath("data"))
  health.info("Theme: " .. (state.get("theme") or require("darkmatter.themes").default))
end

return M
