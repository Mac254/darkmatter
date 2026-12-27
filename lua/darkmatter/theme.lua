local M = {}

local required = {
  "bg",
  "bg_dark",
  "bg_highlight",
  "selection",
  "fg",
  "fg_dark",
  "muted",
  "subtle",
  "accent",
  "red",
  "orange",
  "yellow",
  "green",
  "cyan",
  "purple",
}

function M.validate(palette)
  local missing = vim.tbl_filter(function(key)
    return type(palette[key]) ~= "string" or not palette[key]:match("^#%x%x%x%x%x%x$")
  end, required)
  if #missing > 0 then
    error("Theme colours missing or not in #rrggbb form: " .. table.concat(missing, ", "), 0)
  end
end

local function to_engine(p)
  local blend = require("tokyonight.util").blend
  local function tint(color, amount)
    return blend(color, amount, p.bg)
  end
  return {
    bg = p.bg,
    bg_dark = p.bg_dark,
    bg_dark1 = p.bg_dark,
    bg_highlight = p.bg_highlight,
    blue = p.accent,
    blue0 = p.selection,
    blue1 = p.cyan,
    blue2 = p.accent,
    blue5 = p.cyan,
    blue6 = p.cyan,
    blue7 = tint(p.accent, 0.35),
    comment = p.muted,
    cyan = p.cyan,
    dark3 = p.subtle,
    dark5 = p.muted,
    fg = p.fg,
    fg_dark = p.fg_dark,
    fg_gutter = p.subtle,
    green = p.green,
    green1 = p.green,
    green2 = p.green,
    magenta = p.purple,
    magenta2 = p.red,
    orange = p.orange,
    purple = p.purple,
    red = p.red,
    red1 = p.red,
    teal = p.cyan,
    terminal_black = p.subtle,
    yellow = p.yellow,
    git = { add = p.green, change = p.orange, delete = p.red },
  }
end

local function syntax_groups(p)
  local s = vim.tbl_extend("keep", p.syntax or {}, {
    keyword = p.purple,
    string = p.green,
    number = p.orange,
    constant = p.orange,
    type = p.cyan,
    func = p.accent,
    property = p.fg,
    tag = p.accent,
    attribute = p.yellow,
  })
  local colors = {
    [s.keyword] = {
      "Keyword",
      "Statement",
      "Conditional",
      "Repeat",
      "Exception",
      "Include",
      "@keyword",
      "@keyword.function",
      "@keyword.return",
      "@keyword.import",
      "@keyword.conditional",
      "@keyword.repeat",
      "@keyword.operator",
      "@keyword.exception",
      "@keyword.coroutine",
    },
    [s.string] = { "String", "Character", "@string", "@string.regexp" },
    [s.number] = { "Number", "Float", "@number", "@string.escape" },
    [s.constant] = { "Constant", "Boolean", "@constant", "@constant.builtin", "@function.builtin", "@variable.builtin" },
    [s.type] = { "Type", "@type", "@type.definition", "@constructor", "@lsp.type.class", "@lsp.type.interface" },
    [s.func] = { "Function", "@function", "@function.call", "@function.method", "@function.method.call" },
    [s.tag] = { "@tag", "@tag.builtin" },
    [s.attribute] = { "@tag.attribute", "@attribute" },
    [p.fg] = {
      "Identifier",
      "Operator",
      "@variable",
      "@variable.parameter",
      "@operator",
      "@punctuation.bracket",
      "@punctuation.delimiter",
    },
  }
  local groups = {}
  for color, names in pairs(colors) do
    for _, name in ipairs(names) do
      groups[name] = { fg = color }
    end
  end
  for _, name in ipairs({ "@property", "@variable.member" }) do
    groups[name] = { fg = s.property }
  end
  for _, name in ipairs({ "Comment", "@comment" }) do
    groups[name] = { fg = p.muted, italic = true }
  end
  return groups
end

function M.load(name, palette)
  palette = palette or require("darkmatter.palettes")[name]
  assert(palette, "Unknown theme: " .. name)
  M.validate(palette)

  vim.o.background = palette.background or "dark"
  require("tokyonight.colors").styles[name] = to_engine(palette)
  require("tokyonight.theme").setup({
    style = name,
    cache = false,
    transparent = false,
    styles = { sidebars = "dark", floats = "dark" },
    on_colors = function(colors)
      colors.bg_visual = palette.selection
      colors.bg_search = palette.selection
      colors.border = palette.bg_highlight
      colors.border_highlight = palette.accent
      colors.black = palette.background == "light" and palette.bg or colors.black
      colors.error = palette.red
      colors.warning = palette.orange
      colors.info = palette.accent
      colors.hint = palette.cyan
    end,
  })

  for group, highlight in pairs(syntax_groups(palette)) do
    vim.api.nvim_set_hl(0, group, highlight)
  end
  vim.api.nvim_set_hl(0, "Search", { fg = palette.fg, bg = palette.selection })
  vim.api.nvim_set_hl(0, "CurSearch", { fg = palette.bg, bg = palette.accent })
  vim.api.nvim_set_hl(0, "IncSearch", { link = "CurSearch" })
  vim.g.colors_name = name
end

return M
