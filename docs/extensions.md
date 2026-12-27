# Extensions

Open the list with `Space` `i` `x` or `:Darkmatter extensions`. Type to search, press `Enter` to install or remove, then press `Esc`. You can restart straight away or keep working.

When you open a file type that has no support yet, Darkmatter suggests the matching extension once.

These are Neovim extensions. VS Code extensions do not work here.

## Add a plugin that is not listed

Open `Space` `i` `s`, choose **Plugins**, and add it:

```lua
return {
  { "tpope/vim-surround" },
}
```

It installs on the next start.
