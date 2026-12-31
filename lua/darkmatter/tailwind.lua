local M = {}

M.filetypes = {
  "html",
  "css",
  "scss",
  "less",
  "vue",
  "svelte",
  "astro",
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "php",
  "blade",
  "heex",
}

M.config_files = {
  "tailwind.config.js",
  "tailwind.config.cjs",
  "tailwind.config.mjs",
  "tailwind.config.ts",
}

M.packages = { "tailwindcss", "@tailwindcss/vite", "@tailwindcss/postcss", "@tailwindcss/cli" }

M.class_functions = { "cn", "clsx", "cx", "cva", "tv", "twMerge", "twJoin", "classNames", "classnames" }

M.class_attributes = { "class", "className", "class:list", "classList", "ngClass", "ui", "activeClass" }

local answers = {}

function M.settings()
  return {
    tailwindCSS = {
      classAttributes = M.class_attributes,
      classFunctions = M.class_functions,
      experimental = {
        classRegex = {
          "tw`([^`]*)`",
          "tw\\(([^)]*)\\)",
          { "ui\\s*[:=]\\s*\\{([^}]*)\\}", "[\"'`]([^\"'`]*)[\"'`]" },
          { ':ui\\s*=\\s*"([^"]*)"', "'([^']*)'" },
        },
      },
      lint = { cssConflict = "warning", invalidApply = "error", invalidVariant = "error" },
    },
  }
end

local function read_json(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local content = file:read("*a")
  file:close()
  local ok, decoded = pcall(vim.json.decode, content)
  return ok and type(decoded) == "table" and decoded or nil
end

function M.depends_on_tailwind(package)
  if type(package) ~= "table" then
    return false
  end
  for _, field in ipairs({ "dependencies", "devDependencies", "peerDependencies" }) do
    local list = package[field]
    if type(list) == "table" then
      for _, name in ipairs(M.packages) do
        if list[name] ~= nil then
          return true
        end
      end
    end
  end
  return false
end

function M.root(path)
  return vim.fs.root(path, vim.list_extend({ "package.json" }, M.config_files))
end

function M.uses(path)
  if not path or path == "" then
    return false
  end
  local root = M.root(path)
  if not root then
    return false
  end
  if answers[root] == nil then
    local found = vim.iter(M.config_files):any(function(name)
      return vim.uv.fs_stat(root .. "/" .. name) ~= nil
    end)
    answers[root] = found or M.depends_on_tailwind(read_json(root .. "/package.json"))
  end
  return answers[root]
end

function M.forget()
  answers = {}
end

function M.show_colours(event)
  local client = event.data and vim.lsp.get_client_by_id(event.data.client_id)
  if not client or client.name ~= "tailwindcss" or not vim.lsp.document_color then
    return
  end
  vim.lsp.document_color.enable(true, { bufnr = event.buf, client_id = client.id }, { style = "virtual" })
end

return M
