# Using Darkmatter

A tour of everything Darkmatter does. For a plain list, see [every menu action](menus.md) and [keyboard shortcuts](shortcuts.md).

## Start

```bash
darkmatter
darkmatter ~/code/my-project
darkmatter --last
```

The start screen lists your recent projects. `Alt+P` switches project at any time, and each project reopens with the files you left open.

## Find out what something does

Hold the mouse still over a menu, button, tab, panel header or divider. A small box says what it does and shows its shortcut. In an open menu, the description is on the bottom edge.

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

## Fix errors

- A line with an error has a red background, a red line number and a wavy underline at the exact place. Warnings use the warning colour.
- The message is at the end of the line. Hold the mouse over the underline to read all of it.
- A file with errors has a red tab.
- `F8` goes to the next problem and `Shift+F8` to the one before.
- `Ctrl+.` offers fixes.
- `Ctrl+Shift+M` lists every problem.

## Compare and use Git

The bar beside the line numbers marks what you changed. `F7` and `Shift+F7` move between changes.

### What changed, and when

- **Click a file in the Changes list** (`Ctrl+Shift+G`). The last committed version opens beside the file as it is now. The top of each side says when it was written, and the committed side says by whom. **History** lists every commit that changed the file, and `×` goes back. The list also shows how long ago each file was saved, such as `5m`.
- **Click the coloured bar** beside a line number. A box shows the old and new text of that change, and when each was written.
- `Space` `g` `h` `c` compares the open file, and `Space` `g` `h` `p` shows the change at the cursor.

Git does not record when a line was typed before it is committed. For those changes, the time shown is when the file was last saved.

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

`Space` `g` `c` commits. If some changes are staged, it asks whether to commit only those or everything. `Space` `g` `p` pushes and `Space` `g` `Shift+P` pulls. Pulling stops if both sides have new commits, so it never merges without you. The branch name at the bottom shows `↑` for commits to push and `↓` for commits to pull. The `↓` count is as fresh as your last pull or fetch.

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

## Claude

`Alt+C` opens Claude beside your code. Select code first to share it. Each edit Claude suggests opens as a comparison to accept or reject.

## Look

`Space` `i` `t` changes the theme and `Space` `i` `b` the background image. Background images need the Darkmatter window or Kitty.
