# Development

## Layout

| Path | Purpose |
| --- | --- |
| `lua/config` | Startup, options and shortcuts |
| `lua/plugins` | Changes to bundled plugins |
| `lua/lovince` | Extensions, themes, menus, updates and health check |
| `lua/lovince/ext` | Extensions maintained here |
| `colors` | Lovince themes |
| `templates/user` | Starting point for user settings |
| `lazy-lock.json` | Plugin versions shipped with this release |

Choices such as the theme and installed extensions live in `~/.local/share/lovince-ide`, not in the repository.

## Check a change

```bash
scripts/check.sh
```

This checks formatting, shell scripts and the test suite. The same script runs on every push.

## Add an extension

Add an entry to `lua/lovince/catalog.lua`. Point `module` at a LazyVim extra, or add a file to `lua/lovince/ext`.

## Update the shipped plugins

Run `:Lazy sync`, run the checks, then copy `~/.local/share/lovince-ide/lazy-lock.json` over `lazy-lock.json` and commit it.
