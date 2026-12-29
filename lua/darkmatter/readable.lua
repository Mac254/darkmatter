local M = {}

local text = 4.5
local quiet = 3

M.groups = {
  Comment = text,
  ["@comment"] = text,
  LspInlayHint = text,
  LspCodeLens = text,
  LspCodeLensSeparator = text,
  DiagnosticUnnecessary = text,
  GitSignsCurrentLineBlame = text,
  NonText = quiet,
  LineNr = quiet,
  LineNrAbove = quiet,
  LineNrBelow = quiet,
  NeoTreeDimText = quiet,
  NeoTreeDotfile = quiet,
  NeoTreeFileStats = quiet,
  NeoTreeFileStatsHeader = quiet,
  NeoTreeGitIgnored = quiet,
  NeoTreeMessage = quiet,
  SnacksPickerDir = text,
  SnacksPickerPathIgnored = quiet,
  SnacksPickerPathHidden = quiet,
}

local function channels(color)
  return { math.floor(color / 65536) % 256, math.floor(color / 256) % 256, color % 256 }
end

local function luminance(color)
  local parts = vim.tbl_map(function(channel)
    local value = channel / 255
    return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
  end, channels(color))
  return 0.2126 * parts[1] + 0.7152 * parts[2] + 0.0722 * parts[3]
end

function M.contrast(first, second)
  local a, b = luminance(first), luminance(second)
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

local function mix(from, to, amount)
  local a, b = channels(from), channels(to)
  local result = 0
  for index = 1, 3 do
    result = result * 256 + math.floor(a[index] + (b[index] - a[index]) * amount + 0.5)
  end
  return result
end

M.mix = mix

function M.lift(color, background, target)
  target = target or text
  local towards = luminance(background) < 0.18 and 0xffffff or 0x000000
  for step = 0, 20 do
    local lifted = mix(color, towards, step / 20)
    if M.contrast(lifted, background) >= target then
      return lifted
    end
  end
  return towards
end

function M.apply()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local page = get("Normal").bg or (vim.o.background == "light" and 0xffffff or 0x1a1b26)
  for name, target in pairs(M.groups) do
    local highlight = get(name)
    if highlight.fg then
      local lifted = M.lift(highlight.fg, highlight.bg or page, target)
      if lifted ~= highlight.fg then
        highlight.fg = lifted
        vim.api.nvim_set_hl(0, name, highlight)
      end
    end
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("darkmatter_readable", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = M.apply })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "LazyLoad", callback = vim.schedule_wrap(M.apply) })
  M.apply()
end

return M
