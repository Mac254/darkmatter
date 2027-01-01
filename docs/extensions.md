# Extensions

Open the list with `Space` `i` `x` or `:Darkmatter extensions`. Type to search, press `Enter` to install or remove, then press `Esc`. You can reload straight away or keep working.

When you open a file type that has no support yet, Darkmatter asks once whether to add it. A project that uses Tailwind CSS is offered the Tailwind extension the same way.

These are Neovim extensions. VS Code extensions do not work here.

## Comes with Darkmatter

These 14 extensions are installed from the start. Each one shows **Comes with Darkmatter** in its details, and you can remove any of them. **Diff viewer** is set up by Darkmatter itself; the others use LazyVim's setup with Darkmatter's settings.

| Extension | What it does | How to use it |
| --- | --- | --- |
| TypeScript and JavaScript | Completion, errors, refactoring and debugging for JS and TS | Works as you type. Right-click › **Rename Symbol** renames across files. |
| JSON | Checks JSON files against their schema and completes keys | Works in `package.json`, `tsconfig.json` and other known files |
| YAML | Schema support for CI, Docker Compose and Kubernetes files | Works as you type |
| Markdown | Formatted headings and lists in the editor, a preview and linting | **View › Markdown Preview** or **Markdown Reading View** |
| Prettier | Formats web files when you save | Save. Right-click › **Format** formats now. |
| ESLint | Shows the project's ESLint problems and fixes what it can on save | Problems appear underlined and in **View › Problems** |
| Test runner | Runs, watches and shows results of tests | **Run › Run Nearest Test** or **Run Test File** |
| Debugger | Breakpoints, stepping, variables and the call stack | **Start debugging** and **Toggle breakpoint** on the toolbar, or `F5` and `F9` |
| Task runner | Runs npm scripts, make targets and other tasks | **Run a task** on the toolbar, or **Run › Run Task** |
| Symbol outline | A tree of the functions, classes and other symbols in the file | **Outline** on the toolbar, or **View › Outline** |
| Live rename | Shows a rename in every place while you type it | Right-click › **Rename Symbol** |
| Colour preview | Shows colour values such as `#1e90ff` in their own colour | Works by itself |
| Sticky scroll | Keeps the function you are in visible at the top while scrolling | Works by itself |
| Diff viewer | Side-by-side diffs, file history and merges | Click a file or a commit in Source Control, or **Git › File History** |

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
