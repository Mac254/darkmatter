local readable = require("darkmatter.readable")
local themes = require("darkmatter.themes")

local measured = {
  hints = "LspInlayHint",
  comments = "Comment",
  numbers = "LineNr",
  unused = "DiagnosticUnnecessary",
}

local function read()
  local page = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
  local result = {}
  for id, name in pairs(measured) do
    local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
    local background = highlight.bg or page
    if highlight.fg and background then
      result[id] = readable.contrast(highlight.fg, background)
    end
  end
  return result
end

local rows = {}
pcall(vim.api.nvim_del_augroup_by_name, "darkmatter_readable")
for _, item in ipairs(themes.items) do
  local ok, message = themes.apply(item.id or item.name)
  assert(ok, message)
  local before = read()
  readable.apply()
  rows[#rows + 1] = { theme = item.label, background = item.background, before = before, after = read() }
end
vim.fn.writefile({ vim.json.encode(rows) }, vim.env.BENCH_OUT)
vim.cmd("qall!")
