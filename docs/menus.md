# Every menu action

Hold the mouse over a menu or button to see the same text in Darkmatter.

## File

Open, save and quit.

| Action | What it does | Shortcut |
| --- | --- | --- |
| New File | Starts an empty file. | `Ctrl+N` |
| Open File | Finds a file by typing part of its name. | `Ctrl+P` |
| Open Recent | Lists files you opened before in this project. | `Space` `f` `r` |
| Open Project | Switches to another project and its open files. | `Alt+P` |
| Open Folder | Opens any folder as a project. | `Space` `f` `o` |
| Project Trust | Chooses whether this project may run code here. |  |
| Save | Saves this file. | `Ctrl+S` |
| Save All | Saves every changed file. |  |
| Close Others | Closes every file but this one. |  |
| Close Saved | Closes every file with no unsaved changes. |  |
| Close All | Closes every file. Asks about unsaved ones. |  |
| Settings | Opens your own settings files. | `Space` `i` `s` |
| Reload Darkmatter | Restarts in this window and reopens your files. | `Ctrl+Shift+R` |
| Quit | Closes Darkmatter. Asks about unsaved files. | `Space` `q` `q` |

## Search

Find text, files and definitions.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Find in File | Searches the open file. | `Ctrl+F` |
| Find in Workspace | Searches every file in the project. | `Ctrl+Shift+F` |
| Find and Replace | Changes text across the project, with a preview. | `Space` `s` `r` |
| Go to Definition | Jumps to where this name is defined. | `F12` |
| Peek Definition | Shows the definition without leaving this file. | `Alt+F12` |
| Find Usages | Lists every place this name is used. | `Shift+F12` |
| Go to Symbol | Jumps to a function or variable in this file. | `Ctrl+Shift+O` |
| Command Palette | Finds any command by name. | `F1` |

## View

Panels, problems, themes and reading.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Explorer | Shows or hides the project files. | `Ctrl+B` |
| Outline | Lists the functions and headings in this file. | `Space` `c` `s` |
| Code Map | Shows how the files in this project use each other. | `Alt+M` |
| Code Map as Text | Shows the map inside the editor. |  |
| Map of This File | Shows what uses this file and what it uses. | `Alt+Shift+M` |
| Problems | Lists the errors and warnings. | `Ctrl+Shift+M` |
| Next Problem | Jumps to the next error and explains it. | `F8` |
| Previous Problem | Jumps to the error before and explains it. | `Shift+F8` |
| Markdown Reading View | Switches between formatted and plain Markdown. | `Space` `u` `m` |
| Markdown Preview | Shows the formatted page, with diagrams and maths. | `Space` `c` `p` |
| App Preview | Runs your app and shows it beside the code. | `Space` `c` `w` |
| App Preview at an Address | Shows an app you already started. |  |
| Live HTML Preview | Shows this HTML file, updating as you type. |  |
| Fold Long Lines | Fits long lines to the panel, or stops doing so. | `Alt+Z` |
| Rules for This File | Shows which code rules and formatter this file follows. |  |
| Default Code Rules | Checks projects that have no rules of their own. |  |
| Hints and Usage Counts | Shows or hides the grey notes beside your code. |  |
| Notifications | Shows earlier messages. | `Space` `n` |
| Motion | Sets each animation, or picks a preset. |  |
| Menu Names | Shows or hides File, Edit and the rest in the top bar. |  |
| Reset Layout | Puts every panel back in its first place. |  |
| Type Like VS Code | Keeps files ready to type in, or goes back to Vim. | `Space` `i` `v` |
| Themes | Changes the colours, with a live preview. | `Space` `i` `t` |
| Glass Look | Switches between solid panels and frosted glass. |  |
| Fonts | Chooses or downloads a font, with a live preview. | `Space` `i` `f` |
| Bigger Font | Makes the text in the window bigger. | `Ctrl+=` |
| Smaller Font | Makes the text in the window smaller. | `Ctrl+-` |
| Default Font Size | Puts the text size back to normal. | `Ctrl+0` |
| Background Image | Chooses a wallpaper for the window. | `Space` `i` `b` |
| Extensions | Adds or removes languages and tools. | `Ctrl+Shift+X` |

## Git

Compare, commit, push and history.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Changes | Lists the files you changed. Click one to compare. | `Ctrl+Shift+G` |
| Compare | Compares with a commit, branch, file or the clipboard. | `Space` `g` `v` |
| Close Comparison | Leaves the side-by-side view. | `Space` `g` `V` |
| Changes in This File | Shows the old and new file, who changed it and when. | `Space` `g` `h` `c` |
| Next Change | Jumps to the next edited part of this file. | `F7` |
| Previous Change | Jumps to the edited part before. | `Shift+F7` |
| Show This Change | Shows the old and new text here, and when. | `Space` `g` `h` `p` |
| Stage This Change | Adds only this part to the next commit. | `Space` `g` `h` `s` |
| Undo This Change | Throws away your edits to this part of the file. | `Space` `g` `h` `r` |
| Commit | Saves your changes to Git with a message. | `Space` `g` `c` |
| Commit This File | Saves only the open file to Git with a message. | `Space` `g` `C` |
| Pull | Gets new commits. Stops if the branches have split. | `Space` `g` `P` |
| Push | Sends your commits to the server. | `Space` `g` `p` |
| Switch Branch | Lists branches and moves to the one you pick. |  |
| New Branch | Creates a branch and moves to it. | `Space` `g` `n` |
| Put Changes Aside | Stores all changes, new files too, for later. |  |
| Bring Changes Back | Restores the changes you put aside last. |  |
| File History | Shows each commit that changed this file. | `Space` `g` `h` `f` |
| Commit Log | Lists the commits of this project. | `Space` `g` `l` |
| Who Wrote This Line | Shows the commit and author of this line. | `Space` `g` `h` `b` |
| Authors of This File | Shows the author beside every line. | `Space` `g` `h` `B` |
| Show or Hide Line Authors | Turns the author label at the line end on or off. | `Space` `g` `h` `a` |

## Run

Tasks, tests and debugging.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Run Task | Runs a script such as a build or dev server. | `Space` `o` `o` |
| Run Nearest Test | Runs the test at the cursor. | `Space` `t` `r` |
| Run Test File | Runs every test in this file. | `Space` `t` `t` |
| Start Debugging | Starts the program, or continues after a pause. | `F5` |
| Toggle Breakpoint | Pauses the program at this line when debugging. | `F9` |
| Stop Debugging | Ends the program being debugged. | `Shift+F5` |

## Terminal

Open and hide terminals.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Toggle Terminal | Shows or hides the terminal. It keeps running. | `` Ctrl+` `` |
| New Terminal | Opens one more terminal. | `` Ctrl+Shift+` `` |
| Terminal on the Right | Opens a terminal beside the code. |  |

## Claude

Chat, share code and review edits.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Open or Close Claude | Shows or hides Claude. It keeps running. | `Alt+C` |
| Continue Last Chat | Opens Claude with the latest chat. | `Space` `a` `C` |
| Choose a Past Chat | Lists earlier chats to reopen. | `Space` `a` `r` |
| Share This File | Gives Claude the open file. | `Space` `a` `b` |
| Accept Change | Saves the edit Claude suggests. | `Space` `a` `a` |
| Reject Change | Refuses the edit Claude suggests. | `Space` `a` `d` |
| AI Instructions | Lists files that tell AI tools what to do. |  |
| Find Suspicious Text | Finds hidden text and orders for AI tools. |  |

## Help

Shortcuts, manual and health.

| Action | What it does | Shortcut |
| --- | --- | --- |
| Take the Tour | Walks you round the Darkmatter window. |  |
| Window Guide | Opens the guide to the Darkmatter window. |  |
| Documentation | Opens every Darkmatter guide, with search. |  |
| Keyboard Shortcuts | Searches every shortcut. | `Space` `s` `k` |
| Help Pages | Searches the Neovim manual. | `Space` `s` `h` |
| Health Check | Checks that every tool is installed. | `Space` `i` `h` |
| Check for Updates | Looks for a newer Darkmatter. | `Space` `i` `u` |
| What's New | Lists what changed in each version. |  |
| About | Shows the version. |  |

## Top bar icons

| Icon | What it does | Shortcut |
| --- | --- | --- |
| All Actions | Searches everything Darkmatter can do. | `Space` `m` |
| Files | Shows or hides the project files. | `Ctrl+B` |
| Search | Finds text in every file of the project. | `Ctrl+Shift+F` |
| Changes | Shows or hides the files changed since the last commit. | `Ctrl+Shift+G` |
| Problems | Shows or hides the errors and warnings. | `Ctrl+Shift+M` |
| Outline | Shows or hides the functions and headings in this file. | `Space` `c` `s` |
| Code Map | Shows how the files in this project use each other. | `Alt+M` |
| Terminal | Shows or hides the terminal. It keeps running. | `` Ctrl+` `` |
| Claude | Shows or hides Claude. Select code first to share it. | `Alt+C` |
| Extensions | Adds or removes languages and tools. | `Space` `i` `x` |
| Run | Starts debugging, or continues to the next breakpoint. | `F5` |
| Breakpoint | Pauses the program at this line when debugging. | `F9` |
| Split | Shows the file twice, side by side. Close a copy with its ×. |  |
| Settings | Opens your own settings files. | `Space` `i` `s` |
