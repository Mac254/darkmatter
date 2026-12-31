# Extensions

Open the list with `Space` `i` `x` or `:Darkmatter extensions`. Type to search, press `Enter` to install or remove, then press `Esc`. You can reload straight away or keep working.

When you open a file type that has no support yet, Darkmatter asks once whether to add it. A project that uses Tailwind CSS is offered the Tailwind extension the same way.

These are Neovim extensions. VS Code extensions do not work here.

## Add a plugin that is not listed

Open `Space` `i` `s`, choose **Plugins**, and add it:

```lua
return {
  { "tpope/vim-surround" },
}
```

It installs on the next start.

## What some languages need

| Language | Needed |
| --- | --- |
| Java | Java 21 or newer |
| Kotlin | Java 11 to 23. If your main Java is newer, Darkmatter looks for an older one |
| C# | The .NET 10 SDK. Run `dotnet restore` once in a new project, or common names show as errors |
| Go | Go itself |
| Ruby | Ruby with `gem` |
