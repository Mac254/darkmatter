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

The **Code Map** is a graph of how the files use each other. Open it with `Alt+M` or its icon in the top bar. `Alt+Shift+M` opens it on the file you are in, and so does **Show on Code Map** when you right-click a file in the file list.

It opens in its own window, so you can keep it beside your code. It updates when you save, and it uses your theme's colours.

| View | What it shows |
| --- | --- |
| Areas | The main folders. Lines run from an area to what it uses, and thicker lines mean more links. Click an area to look inside, or a line to list its files |
| All files | Every linked file as a dot. Larger dots are used by more files. Click one to follow its links |
| One file | What uses it is on the left, what it uses is on the right. Hold the mouse over a line to see what they share |

- **Move around:** drag the background, turn the wheel to zoom, and drag a box or dot to move it. `F` shows everything.
- **Find:** press `/` and type part of a name.
- **Open:** click **Open in Darkmatter**, click the middle box, or double-click a dot. The ring marks the file you are in.
- **Go back:** `Backspace` or `Esc`.

The panel on the right lists the **most used** files, **good places to start**, and files **going round in circles**, which need each other and can be hard to change separately. For one file, **Goes together with** lists files that are not linked but belong together, and says why.

The map is made on your computer by reading import lines. It follows path nicknames such as `@/`, packages in the same project, and Vue components loaded without an import. It understands JavaScript, TypeScript, Vue, Svelte, Astro, HTML, CSS, Python, PHP, Lua and C. Installed packages such as `node_modules` are left out. Links made while the program runs, such as a file name built from pieces, are not shown.

Over SSH, or with **View › Code Map as Text**, the map is drawn inside the editor instead.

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
| Go | Staticcheck, and golangci-lint if the project uses it | gofumpt |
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

## The Darkmatter window

`darkmatter --desktop` opens Darkmatter as an app. It has a title bar with a search box, a side rail, a file list, tabs, a status bar and a welcome screen with your recent projects. Typing works like any other editor: **Type like VS Code** is on by default here, so there are no modes. To turn it off, choose **Type Like VS Code** in the command palette.

| Key | Action |
| --- | --- |
| `Ctrl` `Shift` `P` or `F1` | Search every command |
| `Ctrl` `B` | Show or hide the file list |
| `Alt` `C` | Open or close Claude |

| `Ctrl` `Shift` `G` | Show Source Control |
| `Ctrl` `Shift` `E` | Show the open file in the file list |
| `Alt` `←` / `Alt` `→` | Go back or forward |

### Files and folders

The file list hides what `.gitignore` hides. Click a file to open it, or double-click to start typing in it. Click a folder to open it.

- **New:** the buttons above the list, or right-click › **New File** or **New Folder**. A name box opens inside the selected folder. Type a path such as `components/cart/Cart.vue` to create the folders too.
- **Rename:** `F2`, or right-click › **Rename**. Open tabs follow the new name.
- **Delete:** `Delete`, or right-click › **Move to Bin**. Darkmatter asks first, and you can restore it from the bin.
- **Copy Path** and **Copy Relative Path** are on the right-click menu.

The bar above the file shows where it is, such as `storefront › src › components › Cart.vue`. Click any part to show it in the file list. ‹ and › go back and forward. A dot on a tab means unsaved changes. A red name means errors. Middle-click a tab to close it.

### Source Control

The file list colours what changed since the last commit: orange with **M** for a changed file, green with **U** or **A** for a new one, red for a conflict. A folder with changes inside gets a dot in the same colour. The colours update on their own, including edits Claude makes.

The branch icon on the side rail shows how many files changed. It opens Source Control:

- **Changes** lists what changed since the last commit, and **Staged** lists what the next commit will include. Hover a file and press **+** to stage it or **−** to unstage it, or use the buttons on each heading for all files.
- Click a file to compare it with the last commit.
- Write a message and press **Commit**, or `Ctrl` `Enter`. With nothing staged, **Commit All** includes every change.
- **Pull** and **Push** are at the top. The counts beside the branch show commits waiting each way.

When Claude suggests a change, a bar above the file names it with **Accept** and **Reject** buttons. The dot beside **Claude** in the status bar turns green once Claude can see your editor.

If Darkmatter closed without saving, the window recovers your unsaved text when you open the file again. If the file is open in another window, it opens read-only instead.

## Read Markdown

Markdown files open formatted, with headings, tables, checkboxes and code blocks. Start typing to edit the plain text. `Space` `u` `m` switches formatting off and on.

`Space` `c` `p` shows the formatted page, with Mermaid diagrams, maths written as `$x^2$` or `$$ … $$`, and coloured code. In the Darkmatter window it opens beside the file, follows your cursor and updates as you type. Press `Space` `c` `p` again to close it. Elsewhere it opens in your web browser.

In Kitty, Ghostty and WezTerm, diagrams and maths can also draw inside the file. Diagrams need `mmdc` (`npm install -g @mermaid-js/mermaid-cli`) and maths needs `pdflatex` or `tectonic`.

Style warnings for Markdown are off. To turn them on, add this in `Space` `i` `s`, **Plugins**:

```lua
return {
  { "mfussenegger/nvim-lint", opts = { linters_by_ft = { markdown = { "markdownlint-cli2" } } } },
}
```

## Preview your app

In the Darkmatter window (`darkmatter --desktop`), `Space` `c` `w` runs your app and shows it beside the code. Darkmatter starts the project's `dev` script, or `start`, `serve` or `preview` if there is no `dev`, with the project's own package manager. When the script prints its address, the app opens. Saving a file updates it the way your dev server normally does, and ↻ reloads it.

Hold `Alt` over the app to see which component draws each part and where it is written. `Alt`+click opens that file at that line. This works with:

- **React** and **Svelte** in development, at the exact line, with nothing to set up
- **Vue**, at the component's file. For the exact line, add `vite-plugin-vue-inspector` or `code-inspector-plugin` to the project

Press `Space` `c` `w` again to close the preview and stop the dev script. If your app is already running, choose **View › App Preview at an Address** instead.

## Tailwind CSS

Open a project that uses Tailwind, and Darkmatter offers the Tailwind extension once. It finds Tailwind 3 by its `tailwind.config` file and Tailwind 4 by the `tailwindcss` or `@tailwindcss/vite` package.

With it, class names complete and show what they do on hover, and colour classes show a small swatch. This also works inside `cn()`, `clsx()`, `cva()`, `tv()` and `twMerge()`, in `` tw`…` ``, and in `ui` props. Classes that undo each other, such as `p-2 p-4`, are underlined.

## Shaders and 3D

The **Creative coding** extension, in `Space` `i` `x`, adds:

- GLSL and WGSL files with colours, completion and errors
- Shader colours inside JavaScript, after `/* glsl */` or in `` glsl`…` `` and `` wgsl`…` ``
- Snippets: type `gto`, `gtl`, `gscroll`, `gsplit`, `gmm` or `glenis` for GSAP; `three-scene`, `three-orbit`, `three-gltf` or `three-shader` for three.js; `r3f-scene` for React Three Fiber and `tres-scene` for TresJS

three.js has no types of its own. When a file imports it, Darkmatter offers to add `@types/three` with the project's package manager, so suggestions work.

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

## Stay safe

Opening a project can be enough to run its code, because checks and formatters load files from it. Darkmatter asks first.

- **Project trust.** The first time you open a folder, choose **Only look, run nothing** or **Trust this project**. Until you trust it, checks, formatting, debugging and tasks are off, and the top bar says **only looking**. Change it with **File › Project Trust**. Projects you had already opened before this was added stay trusted.
- **Misleading text.** Darkmatter underlines sentences that try to give an AI tool orders, such as telling it to drop its earlier instructions, and words that mix look-alike letters from two alphabets.
- **Hidden text.** Some characters cannot be seen, but programs and AI tools read them. Darkmatter marks them in red and shows what they say. **Claude › Find Suspicious Text** looks through the whole project for both.
- **AI instructions.** Files such as `CLAUDE.md`, `AGENTS.md`, `.mcp.json` and the `.claude` folder tell AI tools what to do. Darkmatter asks before Claude starts if any are new or changed, and tells you if one changes while Claude is open. It also says when part of a file is not in English. **Read them first** shows what changed.
- **Comments in Markdown** are always shown, so nothing is written there without you seeing it.

[How safety works](security.md) explains what this does and does not protect you from.

## Claude

`Alt+C` opens Claude beside your code. Select code first to share it. Each edit Claude suggests opens as a comparison to accept or reject.

The top of the Claude panel shows the account you are signed in with and its plan. Rest the mouse on it for details. To change account, type `/login` in Claude; the header follows within 15 seconds.

## Look

The small words inside code, such as `name:` or `: void`, are hints about the code. They are not in your file. `Space` `u` `h` hides or shows them.

`Space` `i` `t` changes the theme and `Space` `i` `b` the background image. Background images need the Darkmatter window or Kitty.

`Space` `i` `f` changes the font. See [Fonts](themes.md#fonts).

### When something takes time

- **Things you start**, such as a push, an update or a search for suspicious text, show a message with a spinner. After 5 seconds it also counts the time. The same message then shows the result.
- **Language tools** need a moment after you open a project. The status bar at the bottom says when they are starting, working and ready. Until they are ready, definitions and usages may be incomplete, and Darkmatter tells you so.
- **Claude and the Code Map** show that they are starting until they have something to show.
- **Saving Ruby, Kotlin, C# or F#** can pause the editor while the file is tidied. The status bar says so first.

With **View › Motion** set to **Off**, a still `…` replaces the spinner.

### Motion

Lines light up where you land, buttons react when you press them, and a tab shows `✓` when its file is saved.

**View › Motion** lists each kind of movement with its current value. Pick a row to change it:

| Setting | Values |
| --- | --- |
| Preset | Full, Subtle, Off |
| Cursor glide, Cursor trail | Window only |
| Smooth scrolling | Off to slow |
| Indent guide animation, Loading spinners | Off, On |
| Highlight flashes | Off, short, long |
| Code Map movement | Off, Subtle, Full |

Changing one setting makes the preset **Custom**. Setting them all back to a preset's values returns to that preset.

**Follow the system's Reduce motion** is on at first. While your computer asks for less motion, everything stays still, whatever the preset says.
