local M = {}

local function lazyvim(name)
  return "lazyvim.plugins.extras." .. name
end

local function own(name)
  return "darkmatter.ext." .. name
end

M.items = {
  {
    id = "typescript",
    category = "Languages",
    name = "TypeScript and JavaScript",
    module = lazyvim("lang.typescript"),
    default = true,
    about = "Completion, refactoring and debugging for JS and TS",
  },
  {
    id = "json",
    category = "Languages",
    name = "JSON",
    module = lazyvim("lang.json"),
    default = true,
    about = "Validation and completion from schemas",
  },
  {
    id = "yaml",
    category = "Languages",
    name = "YAML",
    module = lazyvim("lang.yaml"),
    default = true,
    about = "Schema support for CI, Compose and Kubernetes files",
  },
  {
    id = "markdown",
    category = "Languages",
    name = "Markdown",
    module = lazyvim("lang.markdown"),
    default = true,
    about = "In-editor rendering, browser preview and linting",
  },
  {
    id = "vue",
    category = "Languages",
    name = "Vue",
    module = lazyvim("lang.vue"),
    ft = { "vue" },
    about = "Vue single-file components with TypeScript",
  },
  {
    id = "svelte",
    category = "Languages",
    name = "Svelte",
    module = lazyvim("lang.svelte"),
    ft = { "svelte" },
    about = "Svelte and SvelteKit components",
  },
  {
    id = "astro",
    category = "Languages",
    name = "Astro",
    module = lazyvim("lang.astro"),
    ft = { "astro" },
    about = "Astro pages and components",
  },
  {
    id = "angular",
    category = "Languages",
    name = "Angular",
    module = lazyvim("lang.angular"),
    ft = { "htmlangular" },
    about = "Angular templates and language service",
  },
  {
    id = "tailwind",
    category = "Languages",
    name = "Tailwind CSS",
    module = lazyvim("lang.tailwind"),
    about = "Class completion, colour swatches and conflicts, also inside cn() and cva()",
  },
  {
    id = "creative",
    category = "Languages",
    name = "Creative coding",
    module = own("creative"),
    about = "GLSL and WGSL shaders, plus GSAP, three.js, React Three Fiber and TresJS snippets",
    ft = { "glsl", "wgsl" },
  },
  {
    id = "python",
    category = "Languages",
    name = "Python",
    module = lazyvim("lang.python"),
    ft = { "python" },
    about = "Type checking, Ruff, debugging and environments",
  },
  {
    id = "go",
    needs = "Go itself",
    category = "Languages",
    name = "Go",
    module = lazyvim("lang.go"),
    ft = { "go", "gomod" },
    about = "gopls, formatting, tests and debugging",
  },
  {
    id = "rust",
    category = "Languages",
    name = "Rust",
    module = lazyvim("lang.rust"),
    ft = { "rust" },
    about = "rust-analyzer, Cargo and crate versions",
  },
  {
    id = "php",
    category = "Languages",
    name = "PHP",
    module = lazyvim("lang.php"),
    ft = { "php", "blade" },
    about = "PHP language server, formatting and debugging",
  },
  {
    id = "java",
    needs = "Java 21 or newer",
    category = "Languages",
    name = "Java",
    module = lazyvim("lang.java"),
    ft = { "java" },
    about = "JDT language server, tests and debugging",
  },
  {
    id = "kotlin",
    needs = "Java 11 to 23. If your main Java is newer, Darkmatter looks for an older one",
    category = "Languages",
    name = "Kotlin",
    module = lazyvim("lang.kotlin"),
    ft = { "kotlin" },
    about = "Language server and ktlint. Needs Java 11 to 23",
  },
  {
    id = "clangd",
    category = "Languages",
    name = "C and C++",
    module = lazyvim("lang.clangd"),
    ft = { "c", "cpp" },
    about = "clangd completion, headers and debugging",
  },
  {
    id = "dotnet",
    needs = "The .NET 10 SDK. Run dotnet restore once in a new project, or common names show as errors",
    category = "Languages",
    name = "C# and .NET",
    module = lazyvim("lang.dotnet"),
    ft = { "cs" },
    about = "Language server, tests and debugging. Needs .NET 10",
  },
  {
    id = "ruby",
    needs = "Ruby with gem",
    category = "Languages",
    name = "Ruby",
    module = lazyvim("lang.ruby"),
    ft = { "ruby" },
    about = "Ruby language server, RuboCop and RSpec",
  },
  {
    id = "dart",
    category = "Languages",
    name = "Dart",
    module = lazyvim("lang.dart"),
    ft = { "dart" },
    about = "Dart and Flutter language support",
  },
  {
    id = "docker",
    category = "Languages",
    name = "Docker",
    module = lazyvim("lang.docker"),
    ft = { "dockerfile" },
    about = "Dockerfile and Compose support",
  },
  {
    id = "terraform",
    category = "Languages",
    name = "Terraform",
    module = lazyvim("lang.terraform"),
    ft = { "terraform" },
    about = "Terraform language server and validation",
  },
  {
    id = "toml",
    category = "Languages",
    name = "TOML",
    module = lazyvim("lang.toml"),
    ft = { "toml" },
    about = "TOML schemas and formatting",
  },
  {
    id = "prisma",
    category = "Languages",
    name = "Prisma",
    module = lazyvim("lang.prisma"),
    ft = { "prisma" },
    about = "Prisma schema support",
  },
  {
    id = "tex",
    category = "Languages",
    name = "LaTeX",
    module = lazyvim("lang.tex"),
    ft = { "tex" },
    about = "VimTeX and TexLab",
  },

  {
    id = "prettier",
    category = "Code quality",
    name = "Prettier",
    module = lazyvim("formatting.prettier"),
    default = true,
    about = "Format web files on save",
  },
  {
    id = "eslint",
    category = "Code quality",
    name = "ESLint",
    module = lazyvim("linting.eslint"),
    default = true,
    about = "Lint and fix with the project's ESLint",
  },
  {
    id = "tests",
    category = "Code quality",
    name = "Test runner",
    module = lazyvim("test.core"),
    default = true,
    about = "Run, watch and inspect tests from the editor",
  },
  {
    id = "vitest",
    category = "Code quality",
    name = "Vitest",
    module = own("vitest"),
    about = "Vitest support for the test runner",
  },
  {
    id = "debugger",
    category = "Code quality",
    name = "Debugger",
    module = lazyvim("dap.core"),
    default = true,
    about = "Breakpoints, stepping, variables and call stack",
  },
  {
    id = "refactoring",
    category = "Code quality",
    name = "Refactoring",
    module = lazyvim("editor.refactoring"),
    about = "Extract and inline functions and variables",
  },

  {
    id = "tasks",
    category = "Workbench",
    name = "Task runner",
    module = lazyvim("editor.overseer"),
    default = true,
    about = "Run npm scripts, make targets and other tasks",
  },
  {
    id = "outline",
    category = "Workbench",
    name = "Symbol outline",
    module = lazyvim("editor.outline"),
    default = true,
    about = "Tree of the symbols in the current file",
  },
  {
    id = "rename",
    category = "Workbench",
    name = "Live rename",
    module = lazyvim("editor.inc-rename"),
    default = true,
    about = "Preview a rename while you type it",
  },
  {
    id = "colors",
    category = "Workbench",
    name = "Colour preview",
    module = lazyvim("util.mini-hipatterns"),
    default = true,
    about = "Show colour values in their own colour",
  },
  {
    id = "context",
    category = "Workbench",
    name = "Sticky scroll",
    module = lazyvim("ui.treesitter-context"),
    default = true,
    about = "Keep the current function visible while scrolling",
  },
  {
    id = "panels",
    category = "Workbench",
    name = "Docked panels",
    module = lazyvim("ui.edgy"),
    about = "Dock side and bottom panels in fixed places",
  },
  {
    id = "harpoon",
    category = "Workbench",
    name = "Pinned files",
    module = lazyvim("editor.harpoon2"),
    about = "Jump between a short list of pinned files",
  },

  {
    id = "diffview",
    category = "Tools",
    name = "Diff viewer",
    module = own("diffview"),
    default = true,
    about = "Side-by-side diffs, file history and merges",
  },
  {
    id = "github",
    category = "Tools",
    name = "GitHub",
    module = lazyvim("util.octo"),
    about = "Issues, pull requests and reviews (needs gh)",
  },
  {
    id = "database",
    category = "Tools",
    name = "Database client",
    module = lazyvim("lang.sql"),
    ft = { "sql" },
    about = "Browse databases and run SQL",
  },
  {
    id = "rest",
    category = "Tools",
    name = "HTTP client",
    module = lazyvim("util.rest"),
    ft = { "http" },
    about = "Send requests from .http files",
  },

  {
    id = "claude-code",
    category = "AI",
    name = "Claude Code",
    module = own("claude"),
    about = "Chat, share code and review changes (needs Claude Code)",
  },
  {
    id = "avante",
    category = "AI",
    name = "Avante",
    module = own("avante"),
    about = "AI sidebar and inline edits (needs an API key)",
  },
  {
    id = "copilot",
    category = "AI",
    name = "GitHub Copilot",
    module = lazyvim("ai.copilot"),
    about = "Inline suggestions (needs a Copilot account)",
  },
}

function M.default_modules()
  local modules = {}
  for _, item in ipairs(M.items) do
    if item.default then
      modules[#modules + 1] = item.module
    end
  end
  return modules
end

function M.find(id)
  for _, item in ipairs(M.items) do
    if item.id == id then
      return item
    end
  end
end

function M.for_filetype(filetype)
  for _, item in ipairs(M.items) do
    if item.ft and vim.tbl_contains(item.ft, filetype) then
      return item
    end
  end
end

return M
