local state = require("darkmatter.state")

local M = {}

M.filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue", "svelte", "astro" }

M.missing_types = {
  three = "@types/three",
}

local checked = {}

function M.snippets_folder()
  return vim.fn.stdpath("config") .. "/assets/snippets/creative"
end

function M.imports(lines)
  local found = {}
  for _, line in ipairs(lines) do
    for name in line:gmatch("from%s+[\"']([^\"']+)[\"']") do
      found[name:match("^(@[^/]+/[^/]+)") or name:match("^([^/]+)")] = true
    end
    for name in line:gmatch("import%s+[\"']([^\"']+)[\"']") do
      found[name:match("^(@[^/]+/[^/]+)") or name:match("^([^/]+)")] = true
    end
  end
  return found
end

function M.package_manager(root)
  local locks = {
    { "bun.lock", { "bun", "add", "-d" } },
    { "bun.lockb", { "bun", "add", "-d" } },
    { "pnpm-lock.yaml", { "pnpm", "add", "-D" } },
    { "yarn.lock", { "yarn", "add", "-D" } },
  }
  for _, lock in ipairs(locks) do
    if vim.uv.fs_stat(root .. "/" .. lock[1]) then
      return vim.deepcopy(lock[2])
    end
  end
  return { "npm", "install", "--save-dev" }
end

function M.needs_types(root, imports)
  local needed = {}
  for library, types in pairs(M.missing_types) do
    if imports[library] and not vim.uv.fs_stat(root .. "/node_modules/" .. types) then
      needed[#needed + 1] = types
    end
  end
  table.sort(needed)
  return needed
end

local function install(root, packages)
  local command = vim.list_extend(M.package_manager(root), packages)
  if vim.fn.executable(command[1]) == 0 then
    return vim.notify(command[1] .. " is not installed. Run this yourself: " .. table.concat(command, " "))
  end
  local job = require("darkmatter.busy").start("Adding " .. table.concat(packages, ", "))
  vim.system(command, { cwd = root, text = true }, function(result)
    vim.schedule(function()
      if result.code == 0 then
        job.done("Added " .. table.concat(packages, ", ") .. ". Suggestions update in a moment.")
        vim.cmd("LspRestart")
      else
        job.done("Could not add them:\n" .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
      end
    end)
  end)
end

function M.check(buffer)
  if not vim.tbl_contains(M.filetypes, vim.bo[buffer].filetype) then
    return
  end
  local path = vim.api.nvim_buf_get_name(buffer)
  local root = path ~= "" and vim.fs.root(path, "package.json")
  if not root or checked[root] then
    return
  end
  local needed = M.needs_types(root, M.imports(vim.api.nvim_buf_get_lines(buffer, 0, 200, false)))
  if #needed == 0 then
    return
  end
  checked[root] = true
  local skipped = state.get("skipped_types") or {}
  if skipped[root] then
    return
  end
  local trusted = require("darkmatter.trust").allows(root)
  local choices = trusted and { "Add them", "Not for this project" } or { "Not for this project" }
  vim.ui.select(choices, {
    prompt = "three.js has no built-in types, so suggestions are limited. Add " .. table.concat(needed, ", ") .. "?",
  }, function(choice)
    if choice == "Add them" then
      return install(root, needed)
    end
    if choice then
      skipped[root] = true
      state.set("skipped_types", skipped)
    end
  end)
end

function M.forget()
  checked = {}
end

function M.setup()
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = vim.api.nvim_create_augroup("darkmatter_creative", { clear = true }),
    callback = function(event)
      if #vim.api.nvim_list_uis() > 0 then
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(event.buf) then
            M.check(event.buf)
          end
        end)
      end
    end,
  })
end

return M
