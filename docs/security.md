# How safety works

No editor can promise that nothing can ever go wrong. This page says what Darkmatter guards against, how, and what is left to you.

## What is guarded

| Risk | What Darkmatter does |
| --- | --- |
| A project runs code when you open it | Nothing from it runs until you trust it. This covers language servers, checks, formatters, debugging, tasks and Git's own file watcher and hooks |
| A project changes your editor's settings | `.nvim.lua`, `.exrc`, `.lazy.lua` and modelines are never read |
| Text you cannot see | Direction tricks, zero-width letters and hidden messages are marked, decoded and listed as problems |
| Orders for AI tools inside ordinary files | Common phrases, in several languages, are underlined and listed |
| Letters that only look English | Words mixing look-alike letters from two alphabets are underlined |
| Hidden or changed orders for AI tools | New and changed instruction files must be allowed before Claude starts. The question says if part of a file is not in English |
| Another program talking to the Code Map | See below |

A folder counts as trusted only by its real location, so a link inside a trusted project does not make another folder trusted. Your home folder as a whole can never be trusted.

## The Code Map window

- It answers only on your own computer, at a new address each time.
- The link works once. It is swapped for a random key that only that window has.
- Requests from other websites, other names or without the key are refused.
- The page can load nothing from the internet and cannot run code it did not come with. File names are shown as plain text.
- It can do one thing to the editor: open a file that is on the map. It never sends a path, only a number.
- It stops 45 seconds after you close the window.

## The app preview

- It runs your project's dev script only after you trust the project.
- It shows only addresses on your own computer, such as `localhost` or `127.0.0.1`. Links to other sites open in your browser instead.
- The page can do one thing to the editor: ask to open a file at a line. Files outside the project, including through links, are refused.
- The dev script stops when you close the preview or Darkmatter.

## What is left to you

- **Trusting a project lets it run code**, just as in other editors.
- **An AI tool can still be misled by ordinary, visible text.** Darkmatter knows common phrases, not every way to word an order, and most attacks are written in plain English. Read what Claude suggests before you accept it, and keep its permission questions on.
- **Claude can do what you allow it to do.** Darkmatter does not limit it once it runs. A Claude started in another program is not checked.
- **The terminal is yours.** Commands you type there run as usual.
- **Extensions and tools come from the internet.** Extension versions are pinned, but they are other people's code.
- **Installed packages are not searched** for hidden text or instructions.
- **Other programs running as you** can change your files, including Darkmatter's.

Found a problem? Open an issue on GitHub, without the details that would let someone use it, and ask for a private way to send them.
