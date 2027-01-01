local state = require("darkmatter.state")

local M = { version = 1 }

local function cache_file()
  return vim.fn.stdpath("data") .. "/theme-palettes.json"
end

local function id_of(item)
  return item.id or item.name
end

function M.palette()
  local theme = require("darkmatter.preview").theme()
  local readable = require("darkmatter.readable")
  local page = tonumber(theme.page:sub(2), 16)
  local kind = vim.api.nvim_get_hl(0, { name = "Type", link = false }).fg
  return {
    dark = theme.dark,
    page = theme.page,
    panel = theme.panel,
    ink = theme.ink,
    quiet = theme.quiet,
    line = theme.line,
    accent = theme.accent,
    string = theme.string,
    keyword = theme.keyword,
    number = theme.number,
    type = ("#%06x"):format(readable.lift(kind or tonumber(theme.ink:sub(2), 16), page, 4.6)),
  }
end

local function stored()
  local saved = state.read(cache_file())
  return saved.version == M.version and type(saved.items) == "table" and saved.items or {}
end

function M.missing()
  local known = stored()
  return vim.tbl_filter(function(item)
    return known[id_of(item)] == nil
  end, require("darkmatter.themes").all())
end

function M.palettes()
  local known = stored()
  local missing = M.missing()
  if #missing == 0 then
    return known
  end
  local themes = require("darkmatter.themes")
  for _, item in ipairs(missing) do
    if themes.apply(id_of(item)) then
      known[id_of(item)] = M.palette()
    end
  end
  themes.apply(themes.current())
  pcall(state.write, cache_file(), { version = M.version, items = known })
  return known
end

function M.themes()
  local palettes = M.palettes()
  local list = {}
  for _, item in ipairs(require("darkmatter.themes").all()) do
    local palette = palettes[id_of(item)]
    if palette then
      list[#list + 1] = {
        id = id_of(item),
        label = item.label,
        background = item.background or (palette.dark and "dark" or "light"),
        custom = item.custom == true,
        palette = palette,
      }
    end
  end
  return list
end

return M
