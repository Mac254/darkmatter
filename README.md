<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo-light.svg" alt="DarkMatter IDE" width="420">
  </picture>
</h1>

A complete code editor built on Neovim. It has familiar shortcuts, menus you can click, an extension manager, themes, debugging, tests and Git. It runs in a terminal or in its own window.

It keeps its own settings and plugins, so it does not change an existing Neovim setup.

## Install

You need Neovim 0.11.2 or newer, Git, curl, tar, ripgrep and a C compiler. Node.js is needed for web languages. [Commands for each system](docs/install.md).

```bash
git clone https://github.com/Mac254/darkmatter.git ~/.config/darkmatter
~/.config/darkmatter/install.sh
```

Then start it:

```bash
darkmatter
darkmatter path/to/project
darkmatter --gui
darkmatter --desktop
darkmatter --last
```

`--gui` needs [Neovide](https://neovide.dev). A [Nerd Font](https://www.nerdfonts.com) is needed for icons.

`--desktop` opens Darkmatter as an app, with a file list, tabs, a command palette, Claude buttons and previews beside the file. Build it once with `scripts/build-desktop.sh`, which needs Rust and Bun.

## What is included

| Area | Included |
| --- | --- |
| Code | Completion ranked by how your project uses names, highlighted errors, go to definition, rename, quick fixes, good-practice checks for each language, format on save |
| Code Map | An interactive graph of how files use each other, where to start reading and which files belong together |
| Safety | Projects run nothing until you trust them, and hidden text and new AI instructions are pointed out |
| Projects | Recent projects on the start screen, and each one reopens with the files you left open |
| Files | Explorer, tabs, quick open, workspace search and replace, sessions |
| Run | Debugger, test runner, task runner, terminal |
| Git | Compare with a commit, branch, file or the clipboard, commit, push, pull, history and line authors |
| Claude | Chat beside your code, share a selection, review each change before it lands |
| Look | 18 themes with live preview, light and dark |
| Extensions | More than 40, from languages to databases and AI |

## First steps

| Action | Shortcut |
| --- | --- |
| Open a file | `Ctrl+P` |
| Command palette | `F1` |
| All menus | `Space` `m` |
| Extensions | `Space` `i` `x` |
| Themes | `Space` `i` `t` |
| Settings | `Space` `i` `s` |

Press `Space` and wait to see everything else.

## Guides

- [Install and update](docs/install.md)
- [Using Darkmatter](docs/guide.md)
- [The Darkmatter window](docs/window.md)
- [Every menu action](docs/menus.md)
- [Keyboard shortcuts](docs/shortcuts.md)
- [Extensions](docs/extensions.md)
- [Themes](docs/themes.md)
- [Settings](docs/settings.md)
- [How safety works](docs/security.md)
- [How it works](docs/how-it-works.md)
- [What's new](CHANGELOG.md)
- [Benchmarks](docs/benchmarks.md)
- [Development](docs/development.md)

## Credits

Built on [Neovim](https://neovim.io), [LazyVim](https://www.lazyvim.org) and [lazy.nvim](https://lazy.folke.io), with plugins from many authors.

## Licence

[MIT](LICENSE). Plugins keep their own licences.

---

<div align="center">
<pre>
╻  ┏━┓╻ ╻╻┏┓╻┏━╸┏━╸╺┳╸┏━╸┏━╸╻ ╻
┃  ┃ ┃┃┏┛┃┃┗┫┃  ┣╸  ┃ ┣╸ ┃  ┣━┫
┗━╸┗━┛┗┛ ╹╹ ╹┗━╸┗━╸ ╹ ┗━╸┗━╸╹ ╹
</pre>
<sub>Darkmatter is made by LovinceTech.</sub>
</div>
