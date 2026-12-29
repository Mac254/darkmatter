# Development

Read [how it works](how-it-works.md) first.

## Layout

| Path | Purpose |
| --- | --- |
| `lua/config` | Startup, options and shortcuts |
| `lua/plugins` | Changes to bundled plugins |
| `lua/darkmatter` | Extensions, themes, menus, updates and health check |
| `lua/darkmatter/ext` | Extensions maintained here |
| `colors` | Darkmatter themes |
| `window` | Change to Neovide that adds background images |
| `benchmarks` | Speed, memory and readability [measurements](benchmarks.md) |
| `templates/user` | Starting point for user settings |
| `lazy-lock.json` | Plugin versions shipped with this release |

Choices such as the theme and installed extensions live in `~/.local/share/darkmatter`, not in the repository.

## Check a change

```bash
scripts/check.sh
```

This checks formatting, shell scripts and the test suite. The same script runs on every push.

After changing a menu, update its guide:

```bash
UPDATE_DOCS=1 scripts/check.sh
```

## Update the Darkmatter window

`scripts/build-window.sh` builds a fixed Neovide version with `window/background-image.patch`. To move to a newer version, change `version` in the script, fix the patch if it no longer applies, and build again.

## Add an extension

Add an entry to `lua/darkmatter/catalog.lua`. Point `module` at a LazyVim extra, or add a file to `lua/darkmatter/ext`.

## Update the shipped plugins

Run `:Lazy sync`, run the checks, then copy `~/.local/share/darkmatter/lazy-lock.json` over `lazy-lock.json` and commit it.

## Folder icons

`scripts/build-icons.py` draws the icons and writes `assets/icons/DarkmatterIcons.ttf` and `icons.json`. It needs Python with `fonttools` and `skia-pathops`.

To add one, draw it in `symbols()`, run the script, then add its id, colour and folder names to `M.kinds` in `lua/darkmatter/folders.lua`. Add new symbols at the end so the existing ones keep their characters. `darkmatter --gui` installs the new font when it starts.
