# The Darkmatter window

The Darkmatter window is Darkmatter as a desktop app: a title bar, a side rail, a sidebar, tabs and a status bar around the editor. Typing works like any other editor, with no modes.

## Open it

- Choose **Darkmatter Desktop** in your application menu, or
- run `darkmatter --desktop` in a terminal, in the folder you want to open.

The first time, a short tour shows where everything is. Take it again from **Help** at the bottom of the side rail.

The window opens the project in that folder. With no project, it shows the welcome screen, which has your recent projects, New file, Open folder, Open project, Preview this app and Ask Claude.

## Around the window

| Part | What it does |
| --- | --- |
| Title bar | Project name and branch. The search box opens the command palette. **Claude** opens Claude beside the code. **Preview** runs your app beside the code. `>_` runs a task from your project. Drag the title bar to move the window, and double-click it to maximise. |
| Toolbar | The menus (File, Search, View, Git, Run, Terminal, Claude, Help) on the left, and buttons for Save, Save All, Find and Replace, Outline, Code Map, Run a Task, Debug, Breakpoint, Terminal and Claude on the right. |
| Side rail | Files, Find in workspace, Claude, Source Control, Problems, Code Map and Extensions at the top; Help, Themes and Settings at the bottom. Hover any icon to see its name and shortcut. |
| Sidebar | Shows Files, Source Control or Extensions. Drag its right edge to resize it. Double-click that edge to reset the width. `Ctrl` `B` hides and shows it. |
| Tabs | One per open file. A dot means unsaved changes, and a red name means errors. Click × or middle-click to close a tab. Right-click a tab for **Close Others**, **Close to the Right**, **Close Saved** (keeps the files you are editing) and **Close All**. |
| Path bar | Where the open file is, such as `storefront › src › App.vue`. Click any part to find it in the file list. ‹ and › go back and forward. |
| Status bar | Branch (click to switch), errors and warnings (click to list them), cursor position, language, language tools, whether Claude is connected, and the current mode. |

## Find anything

`Ctrl` `Shift` `P` or `F1` opens the command palette. Type part of a file name to open it, or a word such as `commit` or `theme` to find a command. Every menu action in Darkmatter is there.

`Ctrl` `Shift` `F` searches the text of every file in the project.

## Files and folders

The file list hides what `.gitignore` hides. Click a file to open it and stay in the list. Double-click to open it and start typing. Click a folder to open or close it.

| To | Do this |
| --- | --- |
| Make a file or folder | The buttons above the list, or right-click › **New File** or **New Folder**. Type a path such as `components/cart/Cart.vue` to make the folders too. |
| Rename | Select it and press `F2`, or right-click › **Rename**. Open tabs follow the new name. |
| Delete | Select it and press `Delete`, or right-click › **Move to Bin**. Darkmatter asks first. It goes to your bin, so you can restore it. |
| Copy its path | Right-click › **Copy Path** or **Copy Relative Path** |
| Find the open file | `Ctrl` `Shift` `E`, or click its name in the path bar |
| Refresh the list | The refresh button above it. The list also refreshes when you come back to the window. |
| Close every folder | The collapse button above the list |

Nothing can be made outside the project, and an existing file is never overwritten.

Changed files are coloured: orange with **M** for changed, green with **U** or **A** for new, red for a conflict. A folder with changes inside gets a dot. The colours update by themselves every few seconds, including edits Claude makes.

## Source Control

The branch icon on the side rail, or `Ctrl` `Shift` `G`. The number on the icon is how many files changed.

1. **Changes** lists what changed since the last commit. Hover a file and press **+** to stage it, or press **+** on the heading to stage everything.
2. **Staged** lists what the next commit includes. **−** unstages.
3. Click a file to compare it with the last commit.
4. Write what changed in the message box and press **Commit**, or `Ctrl` `Enter`. If nothing is staged, the button says **Commit All** and includes every change.
5. **Pull** and **Push** are at the top. The ↑ and ↓ counts beside the branch show commits waiting to go up or come down.
6. **History** lists the commits, newest first, with a graph of branches and merges and the branch names beside them. Hover a commit for its author and date, and click it to see what it changed. Click the **History** heading to fold it away.

## Extensions

The extensions icon on the side rail, or `Ctrl` `Shift` `X`. Installed extensions come first, then the rest by group. Type in the search box to filter them. Press **Install** or **Remove**. Click an extension to see its details: what it adds, which files it turns on for and what it needs. When anything changed, a bar appears: **Apply now** downloads and sets them up. These are Neovim extensions, not VS Code ones.

## Claude

- **Claude** in the title bar, the rail icon, or `Alt` `C` opens and closes Claude beside the code. Claude starts in auto mode, so it works without asking before each step. Press `Shift` `Tab` in the chat to change mode. With text selected, `Alt` `C` asks Claude about the selection.
- When Claude suggests a change, a bar above the file names it with **Accept** and **Reject**.
- The dot beside **Claude** in the status bar turns green once Claude can see your editor.
- To reopen an earlier chat, search the palette for **Continue Last Chat** or **Choose a Past Chat**.

## Arrange panels

Claude, the terminal and the preview are panels you can move and resize.

| To | Do this |
| --- | --- |
| Move Claude or the terminal | Drag its title bar (`⠿ Claude`, `⠿ Terminal`) towards an edge. A highlighted area shows where it goes. |
| Move the preview | Drag the strip at its top towards an edge |
| Open a file beside another | Drag its tab towards an edge of the editor. `Esc` cancels the drag. |
| Resize | Drag the line between two panels. Double-click the line to reset it. |
| Hide, fill the window, close | The `−`, `□` and `×` buttons on a panel's title bar. They light up when you point at them. `❐` puts a filled panel back. |
| Put Claude and the terminal back | Search the palette for **Reset Layout**. Drag the preview back yourself. |

## Terminal

| To | Do this |
| --- | --- |
| Show or hide the terminal | `` Ctrl+` ``. It keeps running while hidden. |
| Open another terminal | `` Ctrl+Shift+` ``, or **New Terminal** in the palette |
| Open one beside the code | **Terminal on the Right** in the palette |
| Paste | `Ctrl` `Shift` `V` or `Shift` `Insert` |
| Copy | Select text with the mouse, then `Ctrl` `Shift` `C` |
| Type again after clicking elsewhere | Click in the terminal |
| Stop a command | `Ctrl` `C` |
| Close a terminal | × on its title bar, or type `exit` |

## Code Map

The map icon on the side rail, the toolbar button, or `Alt` `M` shows how the files in the project use each other, beside the code. Click a file on the map to open it. Close it with its ×.

## Preview

- **Preview** in the title bar runs your app beside the code. Darkmatter starts the project's `dev` script, or `start`, `serve` or `preview`, and opens the app when it prints its address. ↻ reloads it. Alt+click on the page opens the code behind it.
- For a Markdown file, search the palette for **Markdown Preview** to see the formatted page beside it.
- For an HTML file, **Preview** (or **Live HTML Preview** in the palette) shows the page beside the code and updates it as you type, before you save. A stylesheet change applies without reloading, and opening another HTML file moves the preview to it. If the project has a `dev` script, **Preview** runs that instead.
- Close any preview with the × in its corner, or the same command again. Closing the app preview stops its script.

## Where you left off

Each project remembers what you had open, even after a crash or a restart:

- open files and where the cursor was in each
- the Claude chat, reopened where it stopped
- the terminal
- which sidebar view was showing, its width and the folders you had open
- where you put Claude, the terminal and the preview, and their sizes

Files you had split side by side reopen as tabs.

A window only holds its own project's files. **Open Recent** lists the files of this project, and if you open a file from another of your projects, Darkmatter asks whether to switch the window to that project or open the file here this time.

If the window closed without saving, your unsaved text comes back when the file reopens, with a note saying so. If the same file is open in another window, it opens read-only instead.

## Look

The palette icon on the side rail opens the **Look** gallery. **Themes** draws every theme as a small editor in its own colours: search by name, show only dark or light ones, and click one to use it. There are 41 themes, including Darkmatter Black, a near-black version of Darkmatter Dark, and the whole window follows the theme. **Fonts** shows each installed coding font with a line of code, or your own sample text, in its letters. Click one to use it, change the size with − and +, or download a free coding font with one click.

**Panels** in the Themes tab, or **Glass Look** in the palette, switches the window to frosted glass. The file list and side rail float as one glass panel over a soft wash of the theme's colours, the editor sits beside it as a rounded card, and menus, the palette, dialogs and tooltips become frosted glass over your code. It works with every theme, dark or light. If your system asks for less transparency or more contrast, the glass turns solid.

## Help

**Help** at the bottom of the side rail has the tour, this guide, the keyboard shortcuts and **Documentation**. **Window Guide** and **Documentation** are also in the Help menu and the palette.

Documentation opens every Darkmatter guide as formatted pages beside the code. The guides are listed down the left in three groups: getting started, using Darkmatter and how it works. The guide you are reading shows its sections under its name, with the one you are in marked. The search box looks through every guide, headings and text, and lists each match under its guide. Links between guides open in place, and ‹ and › go back and forward. In a narrow panel, **Contents** shows the list.

**Questions** at the end of this guide has quick answers. **Take the Tour** is also in the Help menu and the palette.

## Keys

In a file, `Space` types a space, so the `Space` shortcuts in the rest of the Darkmatter guides do not work there. Use the buttons, the palette or these keys instead.

| Key | Action |
| --- | --- |
| `Ctrl` `Shift` `P` or `F1` | Command palette |
| `Ctrl` `Shift` `F` | Search every file |
| `Ctrl` `B` | Show or hide the sidebar |
| `Ctrl` `Shift` `E` | Show the open file in the file list |
| `Ctrl` `Shift` `G` | Source Control |
| `Ctrl` `Shift` `X` | Extensions |
| `Alt` `M` | Code Map |
| `Alt` `C` | Open or close Claude |
| `` Ctrl+` `` | Show or hide the terminal |
| `` Ctrl+Shift+` `` | New terminal |
| `Ctrl` `Shift` `V` | Paste, in the terminal |
| `Ctrl` `Shift` `C` | Copy, in the terminal |
| `Alt` `←` / `Alt` `→` | Go back or forward |
| `F2` | Rename, in the file list |
| `Delete` | Move to the bin, in the file list |
| `Ctrl` `Enter` | Commit, in the message box |
| `Esc` | Cancel a drag or a rename |

## Questions

### Why does Space type a space instead of opening a menu?

In a file, `Space` types, like any other editor. Use the palette, `Ctrl` `Shift` `P`, for anything the rest of the guides reach with `Space`.

### How do I open a file quickly?

Press `Ctrl` `Shift` `P` and type part of its name.

### How do I find text in every file?

Press `Ctrl` `Shift` `F`.

### Where did the file list go?

Press `Ctrl` `B` to show or hide the sidebar, or click the folder icon at the top of the side rail.

### I deleted a file by mistake. Can I get it back?

Yes. **Move to Bin** puts it in your bin, so restore it from there.

### How do I commit everything at once?

Open Source Control, write a message and press `Ctrl` `Enter`. With nothing staged, the button says **Commit All** and takes every change.

### Where are older commits?

Under **History** in Source Control. Click one to see what it changed, or **Show older commits** at the bottom for more.

### Why does Claude not ask before each step?

It starts in auto mode. Press `Shift` `Tab` in the chat to change mode.

### How do I get an earlier Claude chat back?

Search the palette for **Continue Last Chat** or **Choose a Past Chat**.

### A panel is in the wrong place or too big. How do I fix it?

Double-click the line between two panels to reset its size. **Reset Layout** in the palette puts Claude and the terminal back; drag the preview back yourself.

### Preview does not start my app. Why?

Darkmatter runs the project's `dev`, `start`, `serve` or `preview` script and waits for it to print an address. Check the project has one of them and that it runs in a terminal.

### Can I use VS Code extensions?

No. Extensions here are Neovim extensions. Most languages are covered in the Extensions view.

### Will I lose unsaved work if the window closes?

No. Your unsaved text comes back when the file reopens, with a note saying so.

### How do I change the theme?

Click the palette icon near the bottom of the side rail, move through the list to see each theme, and press `Enter` to keep one.

### How do I reload Darkmatter after a change?

Search the palette for **Reload Darkmatter**, or press `Ctrl` `Shift` `R`. The window reopens in the same project with your files.

### How do I see the tour again?

**Help** at the bottom of the side rail › **Take the tour**.
