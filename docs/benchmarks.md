# Benchmarks

The full results, with charts, are in [benchmarks.pdf](benchmarks.pdf). The raw numbers are in [results.json](../benchmarks/results.json).

Measured on 29 December 2026 with Neovim 0.12.6 and VS Code 1.149.1, on an Intel Core i7-1185G7.

| | Darkmatter | VS Code, no extensions | VS Code, with extensions |
| --- | --- | --- | --- |
| Opening a file, middle of five runs | 0.53 s | 1.95 s | 1.95 s |
| Memory, 25 seconds after opening | 1,485 MB | 1,693 MB | 2,597 MB |

| Typing one letter, middle of 168 | Before | Now |
| --- | --- | --- |
| 400 lines | 6.5 ms | 5.5 ms |
| 10,000 lines | 55 ms | 8.7 ms |
| 30,000 lines | 516 ms | 7 ms |

| | Result |
| --- | --- |
| Code Map, 1,055 files | 282 ms |
| Code Map, links checked by a separate script | 3,645 checked, none missing |
| Themes with hints that are too faint | 16 of 18 before, none now |
| Automatic tests | 49 passed |

## What the numbers do not say

- They come from one computer, on a hidden screen without graphics acceleration.
- The editors start different language tools, so they do not do exactly the same work.
- The link check covers imports with a relative path in JavaScript, TypeScript, Vue and Svelte.
- Typing times stop when the editor has drawn the letter. The keyboard, the window and the screen are not included.
- Processor use while idle is left out, because it changed too much between runs.

## Run it again

You need Linux, Node.js 22 or newer, `Xvfb` and Chromium. The comparison also needs VS Code. Close heavy programs first.

```bash
node benchmarks/run.mjs contrast
node benchmarks/run.mjs tests
node benchmarks/run.mjs typing 400 10000 30000
node benchmarks/run.mjs map ~/code/first ~/code/second
node benchmarks/run.mjs editors ~/code/first src/main.ts
node benchmarks/report.mjs
```

Each command updates its part of `results.json`, and the last one makes the PDF. Projects are only read, and are called Project A, Project B and so on. Your own settings and projects list are not used or changed.

The last `editors` value can be `darkmatter`, `vscode` or `vscodeExtensions` to time one editor. Set `CHROME` if Chromium is not found.

## Files

| Path | Purpose |
| --- | --- |
| `benchmarks/run.mjs` | Runs one part and saves the result |
| `benchmarks/isolated.mjs` | Makes temporary settings |
| `benchmarks/editors.mjs` | Opening time and memory |
| `benchmarks/typing.mjs`, `typing.lua`, `watcher.lua` | Typing speed in a made-up file |
| `benchmarks/map.mjs` | Code Map speed and link check |
| `benchmarks/contrast.lua` | Text contrast in every theme |
| `benchmarks/report.mjs` | Makes the PDF |
