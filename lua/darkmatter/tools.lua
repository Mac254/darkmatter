local M = {}

M.slow_to_start = { "ruby", "eruby", "kotlin", "cs", "fsharp" }

function M.packages()
  local wanted = { ["tree-sitter-cli"] = true }
  local servers = require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
  for name, server in pairs(LazyVim.opts("nvim-lspconfig").servers or {}) do
    local options = type(server) == "table" and server or {}
    if server and options.enabled ~= false and options.mason ~= false and servers[name] then
      wanted[servers[name]] = true
    end
  end
  for _, name in ipairs(LazyVim.opts("mason.nvim").ensure_installed or {}) do
    wanted[name] = true
  end
  local names = vim.tbl_keys(wanted)
  table.sort(names)
  return names
end

function M.install(timeout, tell)
  require("lazy").load({ plugins = { "mason.nvim", "mason-lspconfig.nvim", "nvim-treesitter" } })
  local registry = require("mason-registry")
  local refreshed = false
  registry.refresh(function()
    refreshed = true
  end)
  vim.wait(60000, function()
    return refreshed
  end, 100)

  local pending = {}
  for _, name in ipairs(M.packages()) do
    local ok, package = pcall(registry.get_package, name)
    if ok and not package:is_installed() then
      if not package:is_installing() then
        package:install()
      end
      pending[#pending + 1] = package
    end
  end
  local told
  vim.wait(timeout, function()
    local ready = vim.iter(pending):fold(0, function(count, package)
      return count + (package:is_installing() and 0 or 1)
    end)
    if tell and ready ~= told and #pending > 0 then
      told = ready
      tell(ready, #pending)
    end
    return ready == #pending
  end, 200)

  local parsers = LazyVim.opts("nvim-treesitter").ensure_installed or {}
  pcall(function()
    require("nvim-treesitter").install(LazyVim.dedup(parsers)):wait(timeout)
  end)

  return vim
    .iter(pending)
    :filter(function(package)
      return not package:is_installed()
    end)
    :map(function(package)
      return package.name
    end)
    :totable()
end

return M
