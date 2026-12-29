local map = vim.keymap.set
local darkmatter = require("darkmatter")

local code = require("darkmatter.code")

local function picker(name, opts)
  return function()
    Snacks.picker[name](opts)
  end
end

local claude = require("darkmatter.claude").command

local function dap(name)
  return function()
    darkmatter.with_module("dap", "debugger", function(module)
      module[name]()
    end)
  end
end

map({ "i", "n" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save file" })
map({ "x", "s" }, "<C-s>", "<esc><cmd>w<cr>", { desc = "Save file" })
map("n", "<C-n>", "<cmd>enew<cr>", { desc = "New file" })
map("n", "<C-z>", "u", { desc = "Undo" })
map("i", "<C-z>", "<C-o>u", { desc = "Undo" })
map("n", "<C-y>", "<C-r>", { desc = "Redo" })
map("i", "<C-y>", "<C-o><C-r>", { desc = "Redo" })
map("n", "<C-a>", "ggVG", { desc = "Select all" })
map("i", "<C-a>", "<esc>ggVG", { desc = "Select all" })
map("v", "<C-c>", '"+y', { desc = "Copy" })
map("v", "<C-x>", '"+d', { desc = "Cut" })
map("n", "<C-v>", '"+p', { desc = "Paste" })
map("v", "<C-v>", '"+P', { desc = "Paste" })
map("i", "<C-v>", "<C-r><C-o>+", { desc = "Paste" })
map("c", "<C-v>", "<C-r>+", { desc = "Paste" })
map("n", "<C-q>", "<C-v>", { desc = "Visual block" })

for _, lhs in ipairs({ "<C-/>", "<C-_>" }) do
  map("n", lhs, "gcc", { remap = true, desc = "Toggle comment" })
  map("x", lhs, "gc", { remap = true, desc = "Toggle comment" })
  map("i", lhs, "<esc>gccgi", { remap = true, desc = "Toggle comment" })
end

map("n", "<A-Up>", "<A-k>", { remap = true, desc = "Move line up" })
map("n", "<A-Down>", "<A-j>", { remap = true, desc = "Move line down" })
map("x", "<A-Up>", "<A-k>", { remap = true, desc = "Move selection up" })
map("x", "<A-Down>", "<A-j>", { remap = true, desc = "Move selection down" })

map("n", "<C-p>", picker("smart"), { desc = "Quick open" })
map({ "n", "i" }, "<F1>", picker("commands"), { desc = "Command palette" })
map("n", "<C-S-p>", picker("commands"), { desc = "Command palette" })
map("n", "<C-f>", picker("lines"), { desc = "Find in file" })
map("n", "<C-S-f>", picker("grep"), { desc = "Search workspace" })
map("n", "<C-S-o>", picker("lsp_symbols"), { desc = "Go to symbol" })

map({ "n", "i" }, "<C-b>", "<cmd>Neotree toggle<cr>", { desc = "Toggle explorer" })
map("n", "<C-S-e>", "<cmd>Neotree focus<cr>", { desc = "Focus explorer" })
map("n", "<C-S-g>", "<cmd>Neotree focus git_status<cr>", { desc = "Source control" })
map("n", "<C-S-m>", "<cmd>Trouble diagnostics toggle<cr>", { desc = "Problems" })
map("n", "<C-S-x>", darkmatter.extensions, { desc = "Extensions" })
map({ "n", "i", "t" }, "<C-`>", function()
  Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
end, { desc = "Toggle terminal" })

map("n", "<F2>", "<leader>cr", { remap = true, desc = "Rename symbol" })
map("n", "<F12>", code.definition, { desc = "Go to definition" })
map("n", "<C-LeftMouse>", code.click, { desc = "Go to definition" })
map("n", "<A-F12>", code.peek, { desc = "Peek definition" })
map("n", "<leader>cp", code.peek, { desc = "Peek definition" })
map("n", "<S-F12>", code.usages, { desc = "Find usages" })
map("n", "<leader>cu", code.usages_panel, { desc = "Usages panel" })
map("n", "<A-Left>", "<C-o>", { desc = "Go back" })
map("n", "<A-Right>", "<C-i>", { desc = "Go forward" })
map({ "n", "x" }, "<C-.>", vim.lsp.buf.code_action, { desc = "Quick fix" })

map("n", "<F5>", dap("continue"), { desc = "Start or continue debugging" })
map("n", "<S-F5>", dap("terminate"), { desc = "Stop debugging" })
map("n", "<F9>", dap("toggle_breakpoint"), { desc = "Toggle breakpoint" })
map("n", "<F10>", dap("step_over"), { desc = "Step over" })
map("n", "<F11>", dap("step_into"), { desc = "Step into" })
map("n", "<S-F11>", dap("step_out"), { desc = "Step out" })

map({ "n", "i", "t" }, "<A-c>", claude("ClaudeCode"), { desc = "Open or close Claude" })
map("x", "<A-c>", claude("ClaudeCodeSend"), { desc = "Ask Claude about the selection" })

map({ "n", "i" }, "<A-p>", darkmatter.projects, { desc = "Open project" })
map("n", "<leader>fp", darkmatter.projects, { desc = "Open project" })
map("n", "<leader>fo", darkmatter.folder, { desc = "Open folder" })

map({ "n", "i" }, "<A-m>", function()
  require("darkmatter.map").open()
end, { desc = "Code map" })
map({ "n", "i" }, "<A-S-m>", function()
  require("darkmatter.map").open_current()
end, { desc = "Map of this file" })

map("n", "<leader>m", darkmatter.menu, { desc = "Menu" })
map("n", "<leader>ix", darkmatter.extensions, { desc = "Extensions" })
map("n", "<leader>it", darkmatter.themes, { desc = "Themes" })
map("n", "<leader>ib", darkmatter.background, { desc = "Background image" })
map("n", "<leader>in", function()
  require("darkmatter.background").next()
end, { desc = "Next background image" })
local git = require("darkmatter.git")
local problems = require("darkmatter.problems")

map("n", "<F8>", problems.jump(1), { desc = "Next problem" })
map("n", "<S-F8>", problems.jump(-1), { desc = "Previous problem" })
map("n", "<F7>", git.change("next"), { desc = "Next change" })
map("n", "<S-F7>", git.change("prev"), { desc = "Previous change" })
map("n", "<leader>gv", git.compare, { desc = "Compare" })
map("n", "<leader>gV", git.close_compare, { desc = "Close comparison" })
map("n", "<leader>ghc", function()
  require("darkmatter.changes").open()
end, { desc = "Changes in this file" })
map("n", "<leader>gc", git.commit, { desc = "Commit" })
map("n", "<leader>gC", git.commit_file, { desc = "Commit this file" })
map("n", "<leader>gp", git.push, { desc = "Push" })
map("n", "<leader>gP", git.pull, { desc = "Pull" })
map("n", "<leader>gn", git.new_branch, { desc = "New branch" })
map("n", "<leader>gha", function()
  require("darkmatter.authors").toggle()
end, { desc = "Show or hide line authors" })
map("n", "<leader>is", darkmatter.settings, { desc = "Settings" })
map("n", "<leader>iu", darkmatter.update, { desc = "Update" })
map("n", "<C-S-r>", darkmatter.reload, { desc = "Reload Darkmatter" })
map("n", "<leader>ir", darkmatter.reload, { desc = "Reload Darkmatter" })
map("n", "<leader>ih", darkmatter.health, { desc = "Health check" })
map("n", "<leader>uC", darkmatter.themes, { desc = "Themes" })

if vim.g.neovide then
  local function zoom(factor)
    return function()
      vim.g.neovide_scale_factor = factor and (vim.g.neovide_scale_factor or 1) * factor or 1
    end
  end
  map("n", "<C-=>", zoom(1.1), { desc = "Zoom in" })
  map("n", "<C-->", zoom(1 / 1.1), { desc = "Zoom out" })
  map("n", "<C-0>", zoom(), { desc = "Reset zoom" })
end

local direct = require("darkmatter.direct")
map("n", "<leader>iv", direct.toggle, { desc = "Type like VS Code" })
direct.setup()

require("darkmatter.user").load("keymaps")
