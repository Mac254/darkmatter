# Themes

Open the list with `Space` `i` `t` or `:Lovince themes`. Move through it to preview each theme, press `Enter` to keep one, or `Esc` to go back.

Lovince Dark and Lovince Light are made for this editor. Tokyo Night, Catppuccin, VS Code, GitHub, Kanagawa, Rosé Pine, Gruvbox and Nightfox are also included.

## Make your own

Create a file in `~/.config/lovince-ide/colors`, for example `ocean.lua`:

```lua
require("lovince.theme").load("ocean", {
  background = "dark",
  bg = "#0f1c24",
  bg_dark = "#0b151b",
  bg_highlight = "#182a35",
  selection = "#24465a",
  fg = "#d8e6ec",
  fg_dark = "#b7c9d1",
  muted = "#7d97a3",
  subtle = "#4a626e",
  accent = "#5cb8e6",
  red = "#ff6b6b",
  orange = "#ffa95c",
  yellow = "#f2d16b",
  green = "#7bd88f",
  cyan = "#6fe0d6",
  purple = "#b69cff",
})
```

It appears in the theme list straight away, and updates never touch it. The colours apply to the editor, explorer, menus, tabs, terminal and every bundled plugin.

To set code colours separately, add a `syntax` table with any of `keyword`, `string`, `number`, `constant`, `type`, `func`, `property`, `tag` and `attribute`.
