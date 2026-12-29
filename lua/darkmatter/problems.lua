local M = {}

local severity = vim.diagnostic.severity

M.config = {
  underline = true,
  severity_sort = true,
  update_in_insert = require("darkmatter.direct").enabled(),
  virtual_text = {
    spacing = 3,
    severity = { min = severity.WARN },
    prefix = function(_, index, total)
      return index == total and "● " or ""
    end,
    format = function(problem)
      return require("darkmatter.annotations").short(problem.message)
    end,
  },
  float = { border = "rounded", source = true, header = "" },
  signs = {
    linehl = { [severity.ERROR] = "DarkmatterErrorLine", [severity.WARN] = "DarkmatterWarnLine" },
    numhl = { [severity.ERROR] = "DiagnosticError", [severity.WARN] = "DiagnosticWarn" },
  },
}

local function mix(color, base, amount)
  local result = 0
  for shift = 16, 0, -8 do
    local from = bit.band(bit.rshift(base, shift), 0xff)
    local to = bit.band(bit.rshift(color, shift), 0xff)
    result = bit.bor(result, bit.lshift(math.floor(from + (to - from) * amount + 0.5), shift))
  end
  return result
end

local function colors()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local base = get("Normal").bg or get("StatusLine").bg or (vim.o.background == "light" and 0xffffff or 0)
  local kinds = { Error = 0.16, Warn = 0.1 }
  for kind, amount in pairs(kinds) do
    local color = get("Diagnostic" .. kind).fg
    if color then
      vim.api.nvim_set_hl(0, "Darkmatter" .. kind .. "Line", { bg = mix(color, base, amount) })
      vim.api.nvim_set_hl(0, "DiagnosticUnderline" .. kind, { undercurl = true, sp = color })
    end
  end
end

function M.jump(count)
  return function()
    if #vim.diagnostic.get(0) == 0 then
      return vim.notify("No problems in this file.")
    end
    vim.diagnostic.jump({ count = count, float = true })
  end
end

function M.at(buffer, line, column)
  return vim.tbl_filter(function(item)
    if line < item.lnum or line > item.end_lnum then
      return false
    end
    local first = line == item.lnum and item.col or 0
    local last = line == item.end_lnum and math.max(item.end_col, item.col + 1) or math.huge
    return column >= first and column < last
  end, vim.diagnostic.get(buffer))
end

function M.setup()
  colors()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("darkmatter_problems", { clear = true }),
    callback = colors,
  })
end

return M
