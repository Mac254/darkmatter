# What's new

Versions are numbered `major.minor.patch`. A new **patch** fixes problems, a new **minor** adds features, and a new **major** may change something you rely on.

## Unreleased

### Added

- **Glass look**: an Apple-style mode where the file list floats as frosted glass over a wash of the theme's colours, the editor becomes a rounded card, and menus, the palette and dialogs are frosted over your code; it turns solid when your system asks for less transparency or more contrast
- **A theme and font gallery**: every theme drawn as a small editor in its own colours, with search and dark or light filters, and every coding font showing your own sample text in its letters, with size controls and one-click downloads
- **Live HTML preview**: an HTML file shows beside the code and updates as you type, before you save; stylesheet changes apply without a reload, and the preview follows the page you open
- **Close many files at once**: right-click a tab, or use the File menu, to close other files, files to the right, every saved file or all files; unsaved files are asked about once
- **The window reopens where you left off**: each project brings back its open files, cursor positions, Claude chat, terminal, sidebar, open folders and panel places, even after a crash
- **Extensions in the sidebar**: search, install and remove extensions like the file list, with `Ctrl+Shift+X`
- **Drag to arrange**: drag a tab to an edge to open it beside another file, drag the preview to any side and resize it
- Panel buttons light up under the pointer, and the previews have a close button
- [A guide to the Darkmatter window](docs/window.md)
- **An easier terminal**: paste with `Ctrl+Shift+V`, copy with `Ctrl+Shift+C`, click to type again, and `` Ctrl+Shift+` `` for another terminal
- Claude starts in auto mode
- **A toolbar** in the window: the menus, and buttons for saving, the outline, the Code Map, tasks, debugging, the terminal and Claude
- **Commit history** in Source Control, with a graph of branches and merges; click a commit to see its changes
- **The Code Map opens inside the window**, with a button on the side rail again
- **Extension details**: click an extension to see what it adds, which files it is for and what it needs
- **Help and a first-run tour**: a short walkthrough of the window, built with `@lovince/product-journey`, and the guides open as formatted pages; the tour only loads when it is shown
- The file list colours changed and new files, with a dot on folders that contain changes
- **Darkmatter Black**: Darkmatter Dark's colours on a near-black background
- 22 more dark themes, including Dracula, One Dark, Nord, Monokai Pro, Night Owl, Ayu, Everforest, Carbonfox and Cyberdream; the window takes its colours from each
- **Loading states**: a spinner and the time taken for pushing, pulling, committing, updates and scans, which turns into the result
- The status bar says when the language tools are starting, working and ready
- The Claude panel and the Code Map show that they are starting instead of staying blank
- Installing extensions shows how many tools are ready
- **Fonts**: pick from installed monospace fonts with a live preview, or install one of about 70 free coding fonts; `Ctrl+=`, `Ctrl+-` and `Ctrl+0` change the size
- **Motion settings**: each kind of movement has its own setting under View › Motion, with Full, Subtle and Off presets and the system's Reduce motion respected
- **Tailwind CSS**: offered for projects that use it, with completion inside `cn()`, `clsx()`, `cva()`, `tv()`, `twMerge()` and `ui` props, colour swatches and conflict warnings
- **Creative coding** extension: GLSL and WGSL support, shader colours inside JavaScript strings, GSAP, three.js, React Three Fiber and TresJS snippets, and an offer to add `@types/three`
- **App preview**: `Space c w` runs your dev server and shows the app beside the code in the Darkmatter window; `Alt`+click any part to open the component that draws it
- **Desktop window**: `darkmatter --desktop` opens Darkmatter in its own window, built with `scripts/build-desktop.sh`
- **The Darkmatter window is an app**: title bar, file list, tabs, status bar, welcome screen and a command palette (`Ctrl+Shift+P`), with no modes to learn
- **Claude in the window**: a Claude button, a status dot that shows when Claude can see your editor, and Accept and Reject buttons for the changes it suggests
- The window recovers unsaved text after a crash instead of asking about swap files
- **Files in the window**: new file and folder buttons, a right-click menu, rename with `F2`, move to the bin with `Delete`, and paths like `components/cart/Cart.vue` that create their folders
- **Source Control in the window**: changed and staged files, stage and unstage, commit with a message, pull and push, and a count on the side rail
- **Path bar**: shows where the open file is, with back and forward; click any part to find it in the file list
- Every icon in the window shows a tooltip with its shortcut
- **Markdown preview** beside the file in the Darkmatter window, following the cursor, with Mermaid diagrams, maths and coloured code
- Mermaid diagrams and maths draw inside Markdown files in Kitty, Ghostty and WezTerm

### Fixed

- Reloading the window keeps the project you were in instead of going back to the folder Darkmatter was started from, and right-clicking outside the editor no longer offers the web page's own Reload
- A window keeps to its own project: Open Recent lists only this project's files, and opening a file from another project asks to switch the window first
- Reload in the window reopens it in the same project instead of closing it
- The tour's Next button stays inside the tour box
- A preview can no longer grow past the window and cover the title bar and editor, and tables in guides keep their first column readable
- The Code Map panel closes when the map stops, instead of staying on screen
- ESLint no longer shows an error again and again in projects whose ESLint setup reads other config files, such as `.oxlintrc.json`
- Reopening a project can no longer wipe its saved files if something fails on the way; each reopen is noted in `sessions/restore.log`
- The Code Map says so when its window does not open
- A commit message is kept when the files cannot be prepared

## 0.2.0 - 2026-12-29

### Added

- **Code Map**: an interactive graph of how files use each other, with areas, all files and single file views
- **Project trust**: a project runs nothing until you trust it
- **Suspicious text**: hidden characters, look-alike letters and common orders for AI tools are pointed out
- **AI instructions**: Darkmatter asks before Claude starts if files that instruct it are new or changed
- **Good practices**: each language is checked by default, and a project's own rules win
- **Motion**: full, subtle or off, for the editor and the Code Map
- **Git**: commit and push from the changes list, with counts, and compare with a commit, branch, file or the clipboard
- **History**: see what changed in a file, when, and who wrote each line
- **Projects**: a list of recent projects, and each one reopens with its files
- **Panels**: move, resize, fill, hide and close them, and switch views with icons
- **Suggestions** ranked by how your project uses names
- **Type Like VS Code**: an option for people who do not know Vim
- **Our own window** with wallpapers, folder icons and an icon for each extension
- **Reload in place** that keeps your files and Claude chat
- **Versions**: this page, and the version in Help › About

### Fixed

- Saving with text selected tidies the whole file
- Each Go problem is listed once
- Java and C# support downloads again, after both addresses had stopped working
- Slow Ruby, Kotlin and C# formatters get enough time on the first save
- Kotlin files are tidied on save, and its language server uses an older Java when the newest one is too new for it
- Large tools have 20 minutes to download, so slow connections can finish them

## 0.1.0 - 2026-12-27

- The first version: extensions, themes, language tools, Claude, installer and checks

- Documentation, in Help and the palette, opens every Darkmatter guide in the window, with a sidebar of guides and sections, search across all of them, links between guides and back and forward.
- The window guide has a contents sidebar with search, and a Questions section with quick answers.
