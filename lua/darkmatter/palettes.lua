local M = {}

M["darkmatter-dark"] = {
  background = "dark",
  bg = "#1f1f24",
  bg_dark = "#252529",
  bg_highlight = "#2c2c31",
  selection = "#515b70",
  fg = "#dfdfe0",
  fg_dark = "#d1d1d6",
  muted = "#7f8c98",
  subtle = "#5a5a5f",
  accent = "#409cff",
  red = "#ff453a",
  orange = "#ff9f0a",
  yellow = "#ffd60a",
  green = "#32d74b",
  cyan = "#64d2ff",
  purple = "#bf5af2",
  syntax = {
    keyword = "#ff7ab2",
    string = "#ff8170",
    number = "#d9c97c",
    constant = "#b281eb",
    type = "#9ef1dd",
    func = "#67b7a4",
    property = "#67b7a4",
    tag = "#6bdfff",
    attribute = "#cc9768",
  },
}

M["darkmatter-black"] = vim.tbl_extend("force", M["darkmatter-dark"], {
  bg = "#0a0a0b",
  bg_dark = "#050506",
  bg_highlight = "#161618",
  selection = "#3b4558",
  subtle = "#4d4d53",
})

M["darkmatter-light"] = {
  background = "light",
  bg = "#ffffff",
  bg_dark = "#f2f2f4",
  bg_highlight = "#ececf0",
  selection = "#b3d7ff",
  fg = "#1d1d1f",
  fg_dark = "#3a3a3e",
  muted = "#5d6c79",
  subtle = "#9a9aa0",
  accent = "#0064d2",
  red = "#c41a16",
  orange = "#a34e00",
  yellow = "#7a5c00",
  green = "#1c7a30",
  cyan = "#0f68a0",
  purple = "#6c36a9",
  syntax = {
    keyword = "#9b2393",
    string = "#c41a16",
    number = "#1c00cf",
    constant = "#6c36a9",
    type = "#1c464a",
    func = "#326d74",
    property = "#326d74",
    tag = "#0f68a0",
    attribute = "#815f03",
  },
}

return M
