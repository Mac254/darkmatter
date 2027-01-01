# Keyboard shortcuts

See also [every menu action](menus.md).

Some terminals do not send `Ctrl+Shift` combinations. Use the `Space` version there, or use the window mode.

## General

| Action | Shortcut | Alternative |
| --- | --- | --- |
| Command palette | `F1` | `Ctrl+Shift+P` |
| Every action | `Space` `m` | First icon in the top bar |
| Open a file | `Ctrl+P` | `Space` `Space` |
| Open a project | `Alt+P` | `Space` `f` `p` |
| Open a folder | `Space` `f` `o` | |
| Save | `Ctrl+S` | |
| New file | `Ctrl+N` | `Space` `f` `n` |
| Undo, redo | `Ctrl+Z`, `Ctrl+Y` | `u`, `Ctrl+R` |
| Cut, copy, paste | `Ctrl+X`, `Ctrl+C`, `Ctrl+V` | |
| Select all | `Ctrl+A` | |
| Block selection | `Ctrl+Q` | |
| Toggle comment | `Ctrl+/` | `gcc` |
| Reload Darkmatter | `Ctrl+Shift+R` | `Space` `i` `r` |
| Type like VS Code, on or off | `Space` `i` `v` | **View** menu |
| Move line | `Alt+Up`, `Alt+Down` | `Alt+K`, `Alt+J` |
| Change font | `Space` `i` `f` | **View** menu |
| Font size | `Ctrl+=`, `Ctrl+-`, `Ctrl+0` | Window only |

## Panels

| Action | Shortcut | Alternative |
| --- | --- | --- |
| Explorer | `Ctrl+B` | `Space` `e` |
| Terminal | `` Ctrl+` `` | `Space` `f` `t` |
| New terminal | `` Ctrl+Shift+` `` |  |
| Paste in the terminal | `Ctrl` `Shift` `V` |  |
| Source control | `Ctrl+Shift+G` | `Space` `g` `e` |
| Problems | `Ctrl+Shift+M` | `Space` `x` `x` |
| Extensions | `Ctrl+Shift+X` | `Space` `i` `x` |

Drag the line between two sections to resize them. The line lights up when the mouse is on it. Double-click it to go back to the normal size. The explorer, terminal and Claude panel keep the size you choose.

Move the explorer, terminal or Claude panel by dragging its header. Drop it near the left, right, top or bottom, where a coloured area shows its new place. Dropping it in the middle, or moving the mouse only a little, leaves it where it was. **View › Reset Layout** puts everything back.

The terminal and Claude panels have three buttons at the top right:

| Button | What it does |
| --- | --- |
| `−` | Hide the panel. It keeps running, so open it again with its shortcut |
| `□` | Fill the window. Click `❐` to go back |
| `×` | Close it for good. It asks first if something is still running |

## Code

| Action | Shortcut | Alternative |
| --- | --- | --- |
| Go to definition | `F12` | `Ctrl` and click |
| Peek at a definition | `Alt+F12` | `Space` `c` `p` |
| Code map, map of this file | `Alt+M`, `Alt+Shift+M` | **View** menu |
| Find usages | `Shift+F12` | `gr` |
| Usages panel | `Space` `c` `u` | |
| App preview, window only | `Space` `c` `w` | **View** menu |
| Go back, go forward | `Alt+Left`, `Alt+Right` | `Ctrl+O`, `Ctrl+I` |
| Rename | `F2` | `Space` `c` `r` |
| Quick fix | `Ctrl+.` | `Space` `c` `a` |
| Find in file | `Ctrl+F` | `/` |
| Scroll sideways | `Shift` and mouse wheel | Two fingers on a touchpad |
| Fold long lines | `Alt+Z` | **View** menu |
| See more file tabs | Mouse wheel over the tabs | |
| Search workspace | `Ctrl+Shift+F` | `Space` `/` |

## Problems

| Action | Shortcut |
| --- | --- |
| Next or previous problem | `F8`, `Shift+F8` |
| Quick fix | `Ctrl+.` |
| List all problems | `Ctrl+Shift+M` |

## Git

| Action | Shortcut |
| --- | --- |
| Changes in this file, with dates | `Space` `g` `h` `c` |
| Show the change at the cursor | `Space` `g` `h` `p` |
| Compare | `Space` `g` `v` |
| Close the comparison | `Space` `g` `Shift+V` |
| Next or previous change | `F7`, `Shift+F7` |
| Stage or undo this change | `Space` `g` `h` `s`, `Space` `g` `h` `r` |
| Commit | `Space` `g` `c` |
| Push, pull | `Space` `g` `p`, `Space` `g` `Shift+P` |
| New branch | `Space` `g` `n` |
| File history | `Space` `g` `h` `f` |

## Line authors

The end of the current line shows who last changed it, when, and why.

| Action | Shortcut |
| --- | --- |
| Full details for this line | `Space` `g` `h` `b` |
| Authors of the whole file | `Space` `g` `h` `Shift+B` |
| Show or hide the label | `Space` `g` `h` `a` |

These are in the **Git** menu too. They need a file saved in a Git repository.

## Claude

These need the Claude Code extension and the [Claude Code](https://claude.com/claude-code) app.

| Action | Shortcut |
| --- | --- |
| Open or close Claude | `Alt+C` |
| Ask about selected code | Select it, then `Alt+C` |
| Share the current file | `Space` `a` `b` |
| Accept or reject a change | `Space` `a` `a`, `Space` `a` `d` |
| Continue the last chat | `Space` `a` `C` |

## Run

| Action | Shortcut | Alternative |
| --- | --- | --- |
| Start or continue debugging | `F5` | `Space` `d` `c` |
| Stop debugging | `Shift+F5` | `Space` `d` `t` |
| Toggle breakpoint | `F9` | `Space` `d` `b` |
| Step over, into, out | `F10`, `F11`, `Shift+F11` | `Space` `d` `O`, `i`, `o` |
| Run nearest test | `Space` `t` `r` | |
| Run a task | `Space` `o` `o` | |
