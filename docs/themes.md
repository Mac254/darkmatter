# Themes

In the Darkmatter window, **Themes** on the side rail, **View › Themes** or `Space` `i` `t` opens the gallery. Every theme is drawn as a small editor in its own colours, so you can compare them side by side. Search by name, show only **Dark** or **Light** ones, and click a theme to use it at once. The first time, Darkmatter reads the colours of every theme, which takes a moment; after that the gallery opens straight away.

**Panels** at the top of the gallery switches between **Solid** and **Glass**. Glass floats the file list over a soft wash of the theme's colours and frosts menus, the palette and dialogs. It is also **Glass Look** in the palette.

In a terminal, the same shortcut opens a list instead. Move through it to preview each theme, press `Enter` to keep one, or `Esc` to go back.

Darkmatter Dark, Darkmatter Black and Darkmatter Light are made for this editor. Darkmatter Black is Darkmatter Dark on a near-black background. Also included:

- **Dark:** Tokyo Night (Storm, Night, Moon), Catppuccin (Mocha, Macchiato, Frappé), VS Code Dark+, GitHub (Dark, Dimmed, High Contrast), Kanagawa (Wave, Dragon), Rosé Pine (Main, Moon), Gruvbox Dark, Nightfox, Carbonfox, Duskfox, Nordfox, Terafox, Dracula, One Dark, Nord, Nordic, Everforest Dark, Ayu (Dark, Mirage), Monokai Pro, Night Owl, Solarized Osaka, Cyberdream and Moonfly.
- **Light:** Tokyo Night Day, Catppuccin Latte, VS Code Light+, GitHub Light, Rosé Pine Dawn and Gruvbox Light.

## Fonts

In the Darkmatter window, `Space` `i` `f` or **View › Fonts** opens the **Fonts** tab of the same gallery. Each installed coding font shows a line of code in its own letters, so you can see joined symbols like `=>` and tell `0`, `O`, `1`, `l` and `I` apart. Type your own sample text, change the size with − and + or the slider, and click a font to use it. Below them are about 70 free coding fonts, such as JetBrains Mono, Fira Code, Cascadia Code, Iosevka, Monaspace and Maple Mono. Click **Download** and Darkmatter downloads, installs and switches to it.

In a terminal, the same shortcut opens a list: installed fonts first, each showing as you move to it, then the fonts you can download.

| Action | Shortcut |
| --- | --- |
| Bigger | `Ctrl+=` |
| Smaller | `Ctrl+-` |
| Default size | `Ctrl+0` |

Sizes run from 8 to 32, and your choice is kept. Downloads go to `~/.local/share/fonts/darkmatter`, or `~/Library/Fonts/darkmatter` on a Mac, and need `curl`, `tar` and `unzip`.

Fonts and sizes apply in the Darkmatter window and Neovide. In a terminal, change the terminal's own font.

## Make your own

Create a file in `~/.config/darkmatter/colors`, for example `ocean.lua`:

```lua
require("darkmatter.theme").load("ocean", {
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

## Background image

Open `Space` `i` `b`, or **View › Background Image**, and choose a picture. Pictures come from `~/Pictures/Wallpapers` or `~/Pictures`, or any folder you choose.

- `Space` `i` `n` moves to the next picture.
- **New Image Each Time** picks a different one whenever you open the window.
- **Change Dimming** sets how strongly the picture is toned down behind your code.

The picture shows in the window version, `darkmatter --gui`. It needs one of these:

- **The Darkmatter window**, our build of Neovide with picture support. Run `scripts/build-window.sh` once. It needs [Rust](https://rustup.rs) and Neovide's [build packages](https://neovide.dev/installation.html). Picture and dimming changes show at once.
- **[Kitty](https://sw.kovidgoyal.net/kitty/)**, used when the Darkmatter window is not installed.

Menus and lists keep a solid background so they stay readable.
