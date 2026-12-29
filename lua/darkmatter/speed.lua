local M = {}

local margin = 50

function M.visible(buffer)
  local first, last
  for _, window in ipairs(vim.fn.win_findbuf(buffer)) do
    first = math.min(first or math.huge, vim.fn.line("w0", window))
    last = math.max(last or 0, vim.fn.line("w$", window))
  end
  if first then
    return { math.max(first - 1 - margin, 0), math.min(last + margin, vim.api.nvim_buf_line_count(buffer)) }
  end
end

local limited = false

function M.read_only_what_shows()
  if limited then
    return
  end
  limited = true
  local parse = Snacks.util.parse
  Snacks.util.parse = function(parser, range, done)
    local source = parser:source()
    if range == true and type(source) == "number" then
      range = M.visible(source) or range
    end
    return parse(parser, range, done)
  end
end

function M.setup()
  if _G.Snacks then
    return M.read_only_what_shows()
  end
  vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = M.read_only_what_shows })
end

return M
