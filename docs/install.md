# Install and update

## Requirements

| System | Command |
| --- | --- |
| Debian, Ubuntu, Kali | `sudo apt install git curl tar ripgrep fd-find gcc unzip` |
| Fedora | `sudo dnf install neovim git curl tar ripgrep fd-find gcc unzip` |
| Arch | `sudo pacman -S neovim git curl tar ripgrep fd gcc unzip` |
| macOS | `brew install neovim git ripgrep fd` |

Debian and Ubuntu often ship an older Neovim. Check with `nvim --version`. If it is older than 0.11.2, use a [release from Neovim](https://github.com/neovim/neovim/releases).

Optional: Node.js for web languages, [Neovide](https://neovide.dev) for the window mode, and [lazygit](https://github.com/jesseduffield/lazygit) for a full Git interface.

## Install

```bash
git clone https://github.com/Mac254/darkmatter.git ~/.config/darkmatter
~/.config/darkmatter/install.sh
```

If you clone somewhere else, the installer links `~/.config/darkmatter` to that folder.

| Option | Effect |
| --- | --- |
| `--no-desktop` | Skip the application menu entry |
| `--no-plugins` | Download plugins on first start instead |

Language servers and other tools download with the plugins.

## Update

Run `darkmatter --update`, or `:Darkmatter update` inside the editor. This installs the plugin versions tested with that release. Your settings, theme and extensions stay as they are.

**Help › What's New** lists the changes in each version, and **Help › About** shows the one you have. `darkmatter --version` prints it.

## Fix a problem

Run `darkmatter --health`. It lists missing tools and what they are for.

## Uninstall

```bash
~/.config/darkmatter/uninstall.sh
```

Add `--purge` to also remove plugins, language tools and saved choices.
