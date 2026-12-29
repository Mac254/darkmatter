# Using Darkmatter

A tour of everything Darkmatter does. For a plain list, see [every menu action](menus.md) and [keyboard shortcuts](shortcuts.md).

## Start

```bash
darkmatter
darkmatter ~/code/my-project
darkmatter --last
```

The start screen lists your recent projects. `Alt+P` switches project at any time, and each project reopens with the files you left open.

### Reload

Choose **File › Reload Darkmatter** or press `Ctrl+Shift+R` after an update, a settings change, or when something looks stuck. It restarts in the same window.

- Your files, the cursor, the terminal panel and the same Claude chat come back.
- It asks first about unsaved files and lists the terminal commands it will stop.
- If Claude is still working, choose **Wait for Claude**. Darkmatter asks again when Claude finishes.
- Text you have written to Claude but not sent, and earlier terminal output, do not come back.

## Find out what something does

The icons at the top left switch between Files, Search, Changes, Problems, Outline, Terminal, Claude and Extensions. One click opens a view and another click hides it. Icons of open views are highlighted. The first icon searches every action.

If you prefer File, Edit, View and the other menus in words, choose **View › Menu Names** from the first icon. Choose it again to go back to icons only.

Hold the mouse still over a menu, button, tab, panel header or divider. A small box says what it does and shows its shortcut. In an open menu, the description is on the bottom edge.

## The file list

Folders have a coloured icon, a bold name and an arrow. Files have a small file icon and a lighter name, and come after the folders.

- The symbol on a folder shows what it is for, such as code, tests, images or settings. It comes from the folder's name.
- An open folder looks open, and an empty one is only an outline once you have opened it.
- Orange, purple and grey names keep their Git meaning: changed, new and ignored.
- Right-click a folder or file to create, rename, cut, copy, paste or delete.
- To use another icon, right-click the folder and choose **Change Icon**. It applies to every folder with that name, in all projects. **Automatic** goes back.

The icons are Darkmatter's own font, used in the Darkmatter window. In a terminal you get ordinary folder icons in the same colours. To use the font there too, install `assets/icons/DarkmatterIcons.ttf` and add `vim.g.darkmatter_icons = true` to your `options.lua`.

## Write code

Suggestions appear as you type. `Enter` accepts one. The language server decides what is valid, and your own project decides the order:

- Names you use often come first.
- Names that usually follow the word before them come higher still. After `order.`, the members you use on `order` lead the list.
- A line that is repeated in the project can be completed as a whole. It is marked `used 4 times`.
- Class names such as `text-center` are ordered by use too.
- Deprecated names go to the bottom.

Everything is counted on your computer. No AI service is involved and nothing is sent anywhere. The counts refresh when you save.

`F12` goes to a definition, `Alt+F12` peeks at it, and `Shift+F12` lists every use. The faint text above a function shows how many times it is used.

### Type like VS Code

Darkmatter normally works like Vim: press `i` to type and `Esc` to stop. To have files always ready to type in, choose **View › Type Like VS Code**, or press `Space` `i` `v`. Choose it again to go back.

While it is on:

- `Esc` closes suggestions and small boxes, and stays ready to type.
- `Ctrl` and `F` key shortcuts work while you type.
- `Space` types a space, so `Space` shortcuts do not work in files. Use the menus or `F1`, or press `Ctrl+O` first: `Ctrl+O`, then `Space` `g` `v`.
- `Ctrl+Z` undoes about a word at a time.
- Errors update as you type, and Markdown stays formatted.

Lists, read-only files and Claude's suggested edits are not changed, so their keys work as before.

## Understand a project

The **Code Map** shows how the files use each other. Open it with `Alt+M` or its icon in the top bar. `Alt+Shift+M` opens it on the file you are in, and so does **Show on Code Map** when you right-click a file in the file list.

| Part | What it shows |
| --- | --- |
| Areas | The main folders, how many files they have and which other areas they use. Click one to look inside |
| Most used | The files most others depend on. A change there reaches far |
| Good places to start | Files nothing else uses, such as pages, and how many files each one leads to |
| Going round in circles | Files that need each other, which can be hard to change separately |

Click a file to put it in the middle. What uses it is on the left, what it uses is on the right, and the names between them are what is shared. **Goes together with** lists files that are not linked but belong together, and says why: a test for this file, the same name, changed together in earlier commits, or used by the same files.

Click the middle box, or press `o`, to open the file. `/` finds a file, `Backspace` goes back and `Esc` closes the map.

The map is made on your computer by reading import lines, and is read again each time you open it. It follows path nicknames such as `@/`, packages in the same project, and Vue components loaded without an import. It understands JavaScript, TypeScript, Vue, Svelte, Astro, HTML, CSS, Python, PHP, Lua and C. Installed packages such as `node_modules` are left out. Links made while the program runs, such as a file name built from pieces, are not shown.

## Read the notes beside your code

Grey text is added by Darkmatter and is not part of your file.

| Note | Meaning |
| --- | --- |
| `3 usages` at the end of a line | How often this function or type is used. `Shift+F12` lists the places |
| `: number` after a function | What the function gives back |
| `limit:` before a value | The name of that setting |
| ● and a message | An error or warning. Point at the underlined code to read all of it |

Smaller remarks, such as a name that is never used, are dimmed and underlined without a message. Turn the grey notes on or off with **View › Hints and Usage Counts**.

## Fix errors

- A line with an error has a red background, a red line number and a wavy underline at the exact place. Warnings use the warning colour.
- The message is at the end of the line. Hold the mouse over the underline to read all of it.
- A file with errors has a red tab.
- `F8` goes to the next problem and `Shift+F8` to the one before.
- `Ctrl+.` offers fixes.
- `Ctrl+Shift+M` lists every problem.

## Keep good habits

Darkmatter checks your code against each language's usual good practices, and tidies it when you save.

| Language | Checked by | Tidied by |
| --- | --- | --- |
| JavaScript, TypeScript, Vue, Svelte, Astro | ESLint or Biome if the project uses it, otherwise Oxlint | Prettier |
| Rust | Clippy | rustfmt |
| Python | Ruff and Pyright | Ruff |
| Go | Staticcheck | gofumpt |
| PHP | PHP_CodeSniffer (PSR-12) | PHP CS Fixer |
| C and C++ | clang-tidy | clang-format |

**The project's own rules always win.** Darkmatter's defaults are only used when a project has none. Nothing is added to your project.

The first time you open a file in a new language, Darkmatter asks whether to add support for it. For Rust, it also offers to add Clippy and rustfmt if they are missing. The language itself, such as Rust or Go, has to be installed already.

- **View › Rules for This File** shows what checks the file, and what tidies it on save.
- **View › Default Code Rules** turns Darkmatter's defaults off or on.
- If a changed file has errors, **Commit** shows how many first. You can look at them, or commit anyway. This covers files that are open or already checked, not the whole project.

## Compare and use Git

The bar beside the line numbers marks what you changed. `F7` and `Shift+F7` move between changes.

### What changed, and when

- **Click a file in the Changes list** (`Ctrl+Shift+G`). The last committed version opens beside the file as it is now. The top of each side says when it was written, and the committed side says by whom. **History** lists every commit that changed the file, and `×` goes back. The list also shows how long ago each file was saved, such as `5m`.
- **Click the coloured bar** beside a line number. A box shows the old and new text of that change, and when each was written.
- `Space` `g` `h` `c` compares the open file, and `Space` `g` `h` `p` shows the change at the cursor.

Git does not record when a line was typed before it is committed. For those changes, the time shown is when the file was last saved.

### Commit and push

The number beside the Changes icon in the top bar is how many files you changed. The top of the Changes list has the buttons:

| Button | What it does |
| --- | --- |
| `✓` | Commits: saves your changes to Git with a message |
| `↑2` | Pushes. The number is how many commits are waiting to go to the server |
| `↓1` | Pulls. It appears only when the server has commits you do not have |

- **All your changes:** click `✓`, choose what to commit, write the message and press `Enter`. Choices ending in **and push** send it straight away.
- **One file:** right-click it in the list and choose **Commit This**, or click **Commit** at the top of its comparison.
- **Several files:** right-click each one and choose **Add to Next Commit**. Then click `✓` and choose **Commit only what is staged**.

If a commit is refused, for example by a check in the project, your message is there when you try again. Committing saves every open file first.

The keys are `Space` `g` `c` to commit, `Space` `g` `Shift+C` for the open file, `Space` `g` `p` to push and `Space` `g` `Shift+P` to pull. Pulling stops if both sides have new commits, so it never merges without you. The `↓` count is as fresh as your last pull or fetch.

### After changing branch

Files that exist only on the other branch disappear from disk. If one is open, its tab is crossed out and keeps the old text. Close it with `×`, or go back to the other branch and it returns to normal. Saving it writes the file into the branch you are on now.

### Compare with something else

`Space` `g` `v` compares. Choose one of:

| Choice | Shows |
| --- | --- |
| All uncommitted changes | Everything since the last commit |
| This file since the last commit | Only the open file |
| Staged changes | What the next commit will contain |
| This branch against the main branch | Everything the branch adds |
| Another branch, or an earlier commit | A list to choose from |
| This file with another file | Two files side by side |
| This file with the clipboard | The file beside the text you copied |

Changed words are marked inside each line. `Space` `g` `Shift+V` closes the comparison.

**Undo This Change** cannot be taken back once the file is closed.

## Read Markdown

Markdown files open formatted, with headings, tables, checkboxes and code blocks. Start typing to edit the plain text. `Space` `u` `m` switches formatting off and on, and `Space` `c` `p` opens the file as a web page.

Style warnings for Markdown are off. To turn them on, add this in `Space` `i` `s`, **Plugins**:

```lua
return {
  { "mfussenegger/nvim-lint", opts = { linters_by_ft = { markdown = { "markdownlint-cli2" } } } },
}
```

## Terminals

`` Ctrl+` `` shows and hides the terminal. Click it and type. If the bottom left says `NORMAL`, just type and it goes back to the terminal.

| To | Do this |
| --- | --- |
| Stop a program | `Ctrl+C` |
| Hide the terminal and keep it running | `` Ctrl+` `` or `−` |
| Fill the window | `□` |
| Close it for good | `×`, or type `exit` |

## Arrange the window

Drag the line between two sections to resize them. Drag a panel by its header to move it to another side. **View › Reset Layout** undoes both.

## Find bugs by running step by step

1. Click the line you want to stop at and press `F9`. A mark appears beside it.
2. Press `F5` or click **Run**, then choose how to start the program.
3. When it stops, `F10` goes to the next line, `F11` goes into a function and `F5` continues.

Panels on the left show the variables and how the program got there. What the program prints appears at the bottom and stays there after it ends, until you close it with `×`.

## Claude

`Alt+C` opens Claude beside your code. Select code first to share it. Each edit Claude suggests opens as a comparison to accept or reject.

The top of the Claude panel shows the account you are signed in with and its plan. Rest the mouse on it for details. To change account, type `/login` in Claude; the header follows within 15 seconds.

## Look

The small words inside code, such as `name:` or `: void`, are hints about the code. They are not in your file. `Space` `u` `h` hides or shows them.

`Space` `i` `t` changes the theme and `Space` `i` `b` the background image. Background images need the Darkmatter window or Kitty.
