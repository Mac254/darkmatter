local file, output, watcher = arg[1], arg[2], arg[3]
local words = "const total = items.filter(chosen).length; return price "
local count = 3 * #words

local terminal = vim.fn.jobstart({ "nvim", "-n", "-i", "NONE", "--cmd", "luafile " .. watcher, "+4", file }, {
  pty = true,
  width = 180,
  height = 50,
  cwd = vim.fs.dirname(file),
  env = { TERM = "xterm-256color", DARKMATTER_BENCH_OUT = output .. ".shown" },
})

vim.wait(15000)
vim.fn.chansend(terminal, "A")
vim.wait(1500)

local times = {}
for index = 1, count do
  local position = (index - 1) % #words + 1
  times[index] = vim.uv.hrtime()
  vim.fn.chansend(terminal, words:sub(position, position))
  vim.wait(90 + (index % 7) * 9)
end
vim.wait(500)
vim.fn.chansend(terminal, "\27")
vim.wait(300)
vim.fn.chansend(terminal, ":DarkmatterBenchSave\r")
vim.fn.jobwait({ terminal }, 5000)
vim.fn.jobstop(terminal)

local shown = vim.fn.readfile(output .. ".shown")
assert(#shown >= count, #shown .. " of " .. count .. " letters were drawn")
local result = {}
for index, began in ipairs(times) do
  result[index] = tonumber(tonumber(shown[index]) - began) / 1e6
end
vim.fn.writefile({ vim.json.encode(result) }, output)
