# How Darkmatter works

For anyone changing the code. It explains each part and why it is built that way.

## The layers

1. **Neovim** edits text and talks to language servers.
2. **LazyVim** and its plugins supply completion, search, Git marks and more. Versions are fixed in `lazy-lock.json`.
3. **`lua/plugins`** changes the settings of those plugins.
4. **`lua/darkmatter`** is the code written here: menus, panels, suggestions, projects and the rest.
5. **The Darkmatter window** is Neovide with one patch that draws a background image. Kitty also works, and so does any terminal without images.

`bin/darkmatter` starts it with `NVIM_APPNAME=darkmatter`, so it never touches another Neovim setup.

## Where things are kept

| Path | Holds |
| --- | --- |
| `~/.config/darkmatter` | This repository |
| `~/.config/darkmatter/lua/user` | Your settings, never changed by updates |
| `~/.local/share/darkmatter/settings.json` | Theme, panel sizes and other choices |
| `~/.local/share/darkmatter/projects.json` | Recent projects |
| `~/.local/share/darkmatter/extensions.json` | Installed extensions |

## The modules in `lua/darkmatter`

| Module | Does |
| --- | --- |
| `init` | Starts everything and holds the `:Darkmatter` commands |
| `state` | Reads and writes the files above |
| `menus`, `toolbar`, `tabs` | The top bar, its menus and the file tabs |
| `scroll` | Sideways scrolling, the wheel over the tabs and folding long lines |
| `tips` | The boxes shown when the mouse rests on something |
| `panels`, `panel_buttons` | Resizing, moving, hiding and closing panels |
| `account` | The Claude account shown in the Claude panel's header |
| `typing` | Sends keys to the terminal when a terminal panel is in normal mode |
| `explorer` | Clicks in the file list |
| `missing` | Open files that disappear from disk, for example after changing branch |
| `reload` | Restarts in the same window, then reopens files, the terminal and the same Claude chat |
| `folders` | Folder icons, names and the right-click menu in the file list |
| `direct` | The "Type Like VS Code" setting: keeps files in insert mode |
| `usage` | Counts how the project uses names, and ranks suggestions |
| `debugging` | Opens the debugging panels, and keeps the output when a program ends |
| `map` | The Code Map: `scan` reads the project in a separate process, `graph` matches files, `server` and `window` show the graph in `assets/map`, `init` draws the text version. The last result is kept in the cache folder, so a known project opens at once |
| `trust` | Which projects may run code, and the guards around language servers, checks and formatters |
| `hidden` | Finds and marks text you cannot see |
| `wording` | Finds orders for AI tools and look-alike letters, and which languages a file uses |
| `instructions` | Files that tell AI tools what to do, and the question before Claude starts |
| `release` | The version, What's New, and the note after an update |
| `motion` | How much the editor and the Code Map move |
| `busy` | Loading states. `start` returns a job with `say` and `done` for things the user starts, `wait` covers a panel that is still blank, and `status` is the status bar text for language tools. One timer drives them all and stops when nothing is loading |
| `annotations` | Hints, usage counts and short messages beside the code |
| `speed` | Keeps code reading to the part on screen, so large files stay fast |
| `problems` | Error colours, jumping and finding the problem under the mouse |
| `git` | Compare, commit, push, pull, branches and stashes |
| `practices` | Default code rules, how a project's own rules are found, and the error check before a commit |
| `commit` | Counts changes, and commits and pushes them |
| `changes` | What changed in a file and when, from the Changes list or the coloured bar |
| `authors` | Who wrote the current line |
| `readable` | Strengthens faint text, such as hints and comments, in every theme |
| `reading` | Markdown view |
| `code` | Definitions, usages and peeking |
| `projects`, `background`, `catalog`, `claude`, `health` | Projects, wallpapers, extension list, Claude and health check |

## Suggestions

`usage/init.lua` runs `rg` over the project and pipes the lines into `usage/tokens.awk`. Both are separate processes, so typing never waits for them. The script returns four counts:

- **words**: how often each name appears
- **members**: how often a name comes after a dot
- **follows**: how often one name comes straight after another
- **third**: the same for three names in a row

It also returns the lines that appear more than once. The result is read in small steps to keep the editor responsive. Ignored files, very large files, and formats such as JSON, Markdown and SVG are skipped. Your home folder is never indexed.

`rank` then adds a score to each suggestion from the language server. It uses the logarithm of each count, so a name used 200 times does not bury everything else. The weights are in `M.weights`.

They were chosen by hiding real names in three files of a TypeScript project, asking for suggestions after one letter or a dot, and checking where the right name came. Three other files gave this result:

| Right name is | Before | After |
| --- | --- | --- |
| First | 71 of 184 | 113 of 184 |
| In the first three | 147 of 184 | 152 of 184 |
| In the first five | 152 of 184 | 160 of 184 |

The project index included those files, so expect a little less on brand new code.

When the language server has no answer, `usage/source.lua` offers names from the project.

## Choices worth knowing

- **Menus are drawn here**, because Neovim's own pop-up menus cannot show descriptions.
- **`winrestview` is wrapped** in `code.lua`. Neovim 0.12 adds a blank row to whichever window is active when it draws the usages line, which shifted open pop-ups.
- **Pull uses `--ff-only`**, so it never creates a merge.
- **Git runs without a terminal**, so a missing password fails with a message. It cannot freeze the editor.
- **Panels have their own side** in `vim.w.darkmatter_side`, because the Claude plugin always reopens on the right.
- **A project's own rules win.** `lua/plugins/practices.lua` applies the defaults only when `practices.lua` finds no rule file in the project. The JavaScript defaults are in `assets/rules/oxlint.json`.
- **Neovide is patched, not replaced.** The patch is small, so moving to a new version stays easy.

## What was built, in order

1. The base: extensions, themes, toolbar, keyboard shortcuts, ESLint and Prettier, and Claude
2. Projects with history, wallpapers, definitions and usages
3. The Darkmatter window, its icon and logo
4. Resizable and movable panels with hide, fill and close buttons
5. Line authors
6. Suggestions ranked by project use
7. Error highlighting, Git and compare tools, hover tips, terminal typing and Markdown view
8. What changed and when, from the Changes list and the coloured bar
9. Typing like VS Code, as a choice
10. Our own folder icons and a right-click menu in the file list
11. The Code Map, then tidier hints and faster typing in large files
12. Good-practice checks for each language, on by default
13. The Code Map as an interactive graph, project trust, hidden text and AI instruction checks, and motion settings

## Limits

- VS Code extensions do not work.
- `↓` counts do not update until you pull or fetch.
- The first suggestions after opening a project wait for the language server.
