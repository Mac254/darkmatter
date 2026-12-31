local state = require("darkmatter.state")

local M = {}

local web = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue", "svelte", "astro" }

local rust_rules = {
  "-Wrust_2018_idioms",
  "-Wunsafe_op_in_unsafe_fn",
  "-Wclippy::dbg_macro",
  "-Wclippy::todo",
  "-Wclippy::unimplemented",
  "-Wclippy::unwrap_in_result",
  "-Wclippy::undocumented_unsafe_blocks",
}

local python_rules = { "E", "F", "W", "B", "C4", "SIM", "UP", "RUF" }

local own_rules = {
  eslint = {
    files = {
      "eslint.config.js",
      "eslint.config.mjs",
      "eslint.config.cjs",
      "eslint.config.ts",
      "eslint.config.mts",
      "eslint.config.cts",
      ".eslintrc",
      ".eslintrc.js",
      ".eslintrc.cjs",
      ".eslintrc.json",
      ".eslintrc.yml",
      ".eslintrc.yaml",
    },
    inside = { ["package.json"] = '"eslintConfig"%s*:' },
  },
  biome = { files = { "biome.json", "biome.jsonc" } },
  oxlint = { files = { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts", "oxlint.config.mts" } },
  rust = {
    files = { "clippy.toml", ".clippy.toml" },
    inside = { ["Cargo.toml"] = "%f[^\n%z]%[[%w%.]*lints[%w%.]*%]" },
  },
  python = {
    files = { "ruff.toml", ".ruff.toml", ".flake8", ".pylintrc", "pylintrc" },
    inside = {
      ["pyproject.toml"] = { "%[tool%.ruff", "%[tool%.flake8", "%[tool%.pylint" },
      ["setup.cfg"] = "%[flake8%]",
      ["tox.ini"] = "%[flake8%]",
    },
  },
  php = { files = { "phpcs.xml", "phpcs.xml.dist", ".phpcs.xml", ".phpcs.xml.dist" } },
  clang = { files = { ".clang-tidy" } },
  ruby = { files = { ".rubocop.yml" } },
  kotlin = { files = {}, inside = { [".editorconfig"] = "ktlint" } },
  dotnet = { files = { ".globalconfig" }, inside = { [".editorconfig"] = "dotnet_" } },
  go = { files = { ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" } },
}

local checkers = {
  rust = { name = "Clippy", rules = "rust" },
  python = { name = "Ruff", rules = "python" },
  go = { name = "Staticcheck", own_name = "golangci-lint", rules = "go" },
  php = { name = "PHP_CodeSniffer", rules = "php" },
  c = { name = "clang-tidy", rules = "clang" },
  cpp = { name = "clang-tidy", rules = "clang" },
  sh = { name = "ShellCheck" },
  bash = { name = "ShellCheck" },
  ruby = { name = "RuboCop", rules = "ruby" },
  kotlin = { name = "ktlint", rules = "kotlin" },
  java = { name = "Java compiler checks" },
  cs = { name = ".NET code analysis", rules = "dotnet" },
  dockerfile = { name = "Hadolint" },
  markdown = { name = "markdownlint" },
  terraform = { name = "Terraform validate" },
}

local function read(path)
  local file = io.open(path, "r")
  if not file then
    return ""
  end
  local text = file:read("*a")
  file:close()
  return text
end

function M.enabled()
  return state.get("practices") ~= false
end

function M.has_own(id, path)
  local rules = own_rules[id]
  local home = vim.uv.os_homedir()
  local options = { path = path, upward = true, stop = home, limit = math.huge }
  local found = vim.fs.find(rules.files, options)[1]
  if found then
    return found
  end
  for name, patterns in pairs(rules.inside or {}) do
    for _, file in ipairs(vim.fs.find(name, options)) do
      local text = read(file)
      for _, pattern in ipairs(type(patterns) == "table" and patterns or { patterns }) do
        if text:find(pattern) then
          return file
        end
      end
    end
  end
end

function M.rust_settings(root, settings)
  local analyzer = settings["rust-analyzer"] or {}
  if not M.enabled() or not M.has_clippy() then
    return settings
  end
  analyzer.check = { command = "clippy" }
  if root and not M.has_own("rust", root) then
    analyzer.check.extraArgs = vim.list_extend({ "--no-deps", "--" }, rust_rules)
  end
  settings["rust-analyzer"] = analyzer
  return settings
end

function M.python_options(root, options)
  if M.enabled() and root and not M.has_own("python", root) then
    options = vim.tbl_deep_extend("force", options or {}, { settings = { lint = { select = python_rules } } })
  end
  return options
end

function M.go_settings(root, settings)
  local staticcheck = M.enabled() and not (root and M.has_own("go", root))
  return vim.tbl_deep_extend("force", settings or {}, { gopls = { staticcheck = staticcheck } })
end

function M.web_checker(path)
  if M.has_own("eslint", path) then
    return "ESLint", true
  end
  if M.has_own("biome", path) then
    return "Biome", true
  end
  return "Oxlint", M.has_own("oxlint", path) ~= nil
end

function M.oxlint_root(path)
  local own = M.has_own("oxlint", path)
  if own then
    return vim.fs.dirname(own)
  end
  if not M.enabled() or M.web_checker(path) ~= "Oxlint" then
    return
  end
  return vim.fs.root(path, { ".git" }) or vim.fs.root(path, { "package.json" }) or vim.fs.dirname(path)
end

function M.as_warnings(problems)
  return vim.tbl_map(function(problem)
    return vim.tbl_extend("force", problem, { severity = vim.diagnostic.severity.WARN })
  end, problems)
end

local clippy

function M.has_clippy()
  if clippy == nil then
    clippy = vim.fn.executable("cargo") == 1
      and vim.system({ "cargo", "clippy", "--version" }, { cwd = vim.uv.os_homedir() }):wait(5000).code == 0
  end
  return clippy
end

function M.offer_rust_tools()
  if not M.enabled() or vim.fn.executable("rustup") == 0 or M.has_clippy() or state.get("rust_tools_offered") then
    return
  end
  state.set("rust_tools_offered", true)
  vim.ui.select({ "Add them", "Not now" }, {
    prompt = "Rust's own checker (Clippy) and formatter are not installed",
  }, function(choice)
    if choice ~= "Add them" then
      return
    end
    local job = require("darkmatter.busy").start("Adding Clippy and rustfmt")
    vim.system({ "rustup", "component", "add", "clippy", "rustfmt" }, { text = true }, function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          return job.done("They could not be added:\n" .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
        end
        clippy = nil
        job.done("Clippy and rustfmt are ready. Reload Darkmatter to use them.")
      end)
    end)
  end)
end

function M.describe(buffer)
  local path = vim.api.nvim_buf_get_name(buffer)
  local filetype = vim.bo[buffer].filetype
  local name, theirs
  if vim.tbl_contains(web, filetype) then
    name, theirs = M.web_checker(path)
  elseif checkers[filetype] then
    local checker = checkers[filetype]
    theirs = checker.rules and M.has_own(checker.rules, path) ~= nil
    name = theirs and checker.own_name or checker.name
  end
  local lines = {}
  if not name then
    lines[1] = "Rules: none for this kind of file"
  elseif theirs then
    lines[1] = "Rules: " .. name .. ", with this project's own settings"
  elseif M.enabled() then
    lines[1] = "Rules: " .. name .. ", with Darkmatter's defaults"
  else
    lines[1] = "Rules: off, because this project has none of its own"
  end
  if filetype == "rust" and not M.has_clippy() then
    lines[1] = "Rules: the basic Rust check. Add Clippy for more: rustup component add clippy"
  end
  local extension = require("darkmatter.catalog").for_filetype(filetype)
  local missing = extension and not require("darkmatter.extensions").installed()[extension.module]
  if missing and not vim.tbl_contains(web, filetype) then
    lines[1] = "Rules: none yet. Install " .. extension.name .. " in Extensions"
  end
  local formatters = vim.tbl_filter(function(formatter)
    return formatter.active
  end, LazyVim.format.resolve(buffer))
  local names = vim.iter(formatters):map(function(formatter)
    return formatter.resolved
  end)
  local listed = table.concat(names:flatten():totable(), ", ")
  lines[2] = "On save: "
    .. (
      listed == "" and "nothing changes"
      or LazyVim.format.enabled(buffer) and "formatted by " .. listed
      or "formatting is off"
    )
  return lines
end

function M.show()
  local buffer = vim.api.nvim_get_current_buf()
  if vim.bo[buffer].buftype ~= "" or vim.api.nvim_buf_get_name(buffer) == "" then
    return vim.notify("Open a file first to see its rules.")
  end
  vim.notify(table.concat(M.describe(buffer), "\n"), vim.log.levels.INFO, { title = "Code Rules" })
end

function M.toggle()
  state.set("practices", not M.enabled())
  vim.notify(
    (M.enabled() and "Darkmatter's code rules are on." or "Only each project's own rules apply now.")
      .. "\nReload Darkmatter to use this everywhere."
  )
end

function M.errors_in(root, files)
  local changed = {}
  for _, file in ipairs(files) do
    changed[vim.fs.joinpath(root, file.path)] = true
  end
  local problems = vim.diagnostic.get(nil, { severity = vim.diagnostic.severity.ERROR })
  return vim.tbl_filter(function(problem)
    return changed[vim.fs.normalize(vim.api.nvim_buf_get_name(problem.bufnr))] == true
  end, problems)
end

function M.before_commit(root, files, continue)
  local errors = M.enabled() and M.errors_in(root, files) or {}
  if #errors == 0 then
    return continue()
  end
  vim.ui.select({ "Show the errors", "Commit anyway", "Cancel" }, {
    prompt = #errors == 1 and "1 error in the changed files" or #errors .. " errors in the changed files",
  }, function(choice)
    if choice == "Commit anyway" then
      return continue()
    end
    if choice == "Show the errors" then
      vim.cmd("Trouble diagnostics open focus=true filter.severity=vim.diagnostic.severity.ERROR")
    end
  end)
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("darkmatter_practices", { clear = true }),
    pattern = "rust",
    callback = function(event)
      if vim.bo[event.buf].buftype == "" and #vim.api.nvim_list_uis() > 0 then
        vim.schedule(M.offer_rust_tools)
      end
    end,
  })
end

return M
