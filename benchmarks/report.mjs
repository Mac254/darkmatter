import { spawnSync } from 'node:child_process'
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'

const here = import.meta.dirname
const { about, contrast, editors, map, tests, typing, typingBefore } = JSON.parse(readFileSync(join(here, 'results.json'), 'utf8'))
const output = resolve(here, '../docs/benchmarks.pdf')

const blue = '#257de0'
const grey = '#8a8f98'
const orange = '#f47230'

const escape = (value) => String(value).replace(/[&<>"]/g, (letter) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[letter])
const count = (value) => value.toLocaleString('en-US')
const total = (key) => map.reduce((sum, item) => sum + item[key], 0)

const names = [
  { id: 'darkmatter', name: 'Darkmatter', color: blue },
  { id: 'vscode', name: 'VS Code, no extensions', color: grey },
  { id: 'vscodeExtensions', name: 'VS Code, with extensions', color: orange },
]

const bars = (rows, format) => {
  const label = 130
  const plot = 320
  const height = rows.length * 20
  const top = Math.max(...rows.map((row) => row.value))
  const best = Math.min(...rows.map((row) => row.value))
  return `<svg viewBox="0 0 520 ${height}" width="520" height="${height}">${rows.map((row, index) => {
    const width = Math.max(2, (row.value / top) * plot)
    const y = index * 20 + 3
    return `<text x="${label - 6}" y="${y + 10}" text-anchor="end" class="axis">${escape(row.name)}</text>
      <rect x="${label}" y="${y}" width="${width}" height="14" rx="2" fill="${row.color}"/>
      <text x="${label + width + 5}" y="${y + 10}" class="value${row.value === best ? ' best' : ''}">${format(row.value)}</text>`
  }).join('')}</svg>`
}

const editorBars = (key, format) => bars(names.map((item) => ({ ...item, value: editors[item.id][key] })), format)

const dots = (key) => {
  const label = 130
  const plot = 340
  const top = 12
  const step = 17
  const height = contrast.length * step
  const place = (value) => label + (Math.min(value, top) / top) * plot
  return `<svg viewBox="0 0 520 ${height + 14}" width="520" height="${height + 14}">
    <line x1="${place(4.5)}" x2="${place(4.5)}" y1="0" y2="${height}" stroke="#191919" stroke-dasharray="2 2"/>
    <text x="${place(4.5)}" y="${height + 11}" text-anchor="middle" class="axis">4.5</text>
    ${contrast.map((row, index) => {
      const y = index * step + step / 2
      const [before, after] = [row.before[key], row.after[key]]
      return `<text x="${label - 6}" y="${y + 3}" text-anchor="end" class="axis">${escape(row.theme)}</text>
        <line x1="${label}" x2="${label + plot}" y1="${y}" y2="${y}" stroke="#eeeeee"/>
        <line x1="${place(before)}" x2="${place(after)}" y1="${y}" y2="${y}" stroke="${blue}" stroke-width="2"/>
        <circle cx="${place(before)}" cy="${y}" r="3.5" fill="${grey}"/>
        <circle cx="${place(after)}" cy="${y}" r="3.5" fill="${blue}"/>
        <text x="${label + plot + 6}" y="${y + 3}" class="value">${before.toFixed(1)} → ${after.toFixed(1)}</text>`
    }).join('')}
  </svg>`
}

const readability = [
  ['hints', 'Hints in the code', 4.5],
  ['comments', 'Comments', 4.5],
  ['unused', 'Unused names', 4.5],
  ['numbers', 'Line numbers', 3],
].map(([key, name, target]) => {
  const rows = contrast.filter((row) => row.before[key] && row.after[key])
  return {
    name,
    target,
    themes: rows.length,
    before: Math.min(...rows.map((row) => row.before[key])),
    after: Math.min(...rows.map((row) => row.after[key])),
    low: rows.filter((row) => row.before[key] < target).length,
    still: rows.filter((row) => row.after[key] < target).length,
  }
})

const table = (head, rows) =>
  `<table><thead><tr>${head.map((cell) => `<th>${cell}</th>`).join('')}</tr></thead><tbody>${rows.map((row) => `<tr>${row.map((cell) => `<td>${cell}</td>`).join('')}</tr>`).join('')}</tbody></table>`

const seconds = (value) => `${(value / 1000).toFixed(2)} s`
const range = (id) => `${seconds(Math.min(...editors[id].open))} to ${seconds(Math.max(...editors[id].open))}`

const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Darkmatter benchmarks</title><style>
  @page { size: A4; margin: 16mm 14mm; }
  * { box-sizing: border-box; }
  body { font: 10pt/1.45 system-ui, 'Segoe UI', sans-serif; color: #191919; margin: 0; }
  h1 { font-size: 20pt; margin: 0 0 2pt; letter-spacing: -0.01em; }
  h2 { font-size: 13pt; margin: 18pt 0 4pt; break-after: avoid; }
  h3 { font-size: 10pt; margin: 8pt 0 3pt; break-after: avoid; }
  p { margin: 0 0 6pt; max-width: 72ch; }
  .meta { color: #666; margin-bottom: 12pt; }
  .summary { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8pt; margin: 10pt 0; }
  .stat { border: 1px solid #e5e5e5; border-radius: 6pt; padding: 8pt 10pt; }
  .stat b { display: block; font-size: 15pt; font-variant-numeric: tabular-nums; }
  .stat span { color: #666; font-size: 8.5pt; }
  svg { display: block; break-inside: avoid; }
  svg text { font-family: inherit; }
  .axis { font-size: 8.5px; fill: #666; }
  .value { font-size: 8.5px; fill: #191919; font-variant-numeric: tabular-nums; }
  .value.best { font-weight: 700; }
  .key { font-size: 9pt; color: #666; }
  .key i { display: inline-block; width: 7pt; height: 7pt; border-radius: 50%; margin: 0 3pt 0 8pt; }
  table { width: 100%; border-collapse: collapse; font-size: 9pt; font-variant-numeric: tabular-nums; break-inside: avoid; margin: 4pt 0 8pt; }
  th, td { text-align: left; padding: 4pt 6pt; border-bottom: 1px solid #e5e5e5; }
  th { color: #666; font-weight: 600; }
  figure { margin: 0; break-inside: avoid; }
  ul { margin: 0 0 6pt; padding-left: 14pt; }
  li { margin-bottom: 2pt; }
  .page { break-before: page; }
</style></head><body>
  <h1>Darkmatter benchmarks</h1>
  <div class="meta">${about.date} · Neovim ${about.neovim} · VS Code ${about.vscode} · ${escape(about.cpu)}, ${about.threads} threads</div>
  <p>How fast Darkmatter opens, how much memory it uses, how quickly it shows what you type, how well the Code Map reads a project, and how readable its themes are.</p>
  <div class="summary">
    <div class="stat"><b>${seconds(editors.darkmatter.median)}</b><span>to open a file, against ${seconds(editors.vscode.median)} for VS Code without extensions</span></div>
    <div class="stat"><b>${total('missing')} missing</b><span>of ${count(total('checked'))} file links checked on the Code Map</span></div>
    <div class="stat"><b>${readability.reduce((sum, row) => sum + row.still, 0)} below target</b><span>for text contrast, across ${contrast.length} themes</span></div>
    <div class="stat"><b>${tests.passed} of ${tests.passed + tests.failed}</b><span>automatic tests passed</span></div>
  </div>

  <h2>Opening a file</h2>
  <p>Time from starting the program until the file is on screen. Middle value of five runs, after one warm-up. Lower is better.</p>
  ${editorBars('median', seconds)}
  <p class="key">Fastest to slowest run: Darkmatter ${range('darkmatter')}, VS Code ${range('vscode')}, with extensions ${range('vscodeExtensions')}.</p>

  <h2>Memory</h2>
  <p>Measured 25 seconds after opening the same file, counting every process the editor started, including the language tools.</p>
  ${editorBars('memory', (value) => `${count(value)} MB`)}

  <h2>Typing</h2>
  <p>Time from a key press until the editor has drawn the letter, for ${typing[0].letters} letters in a TypeScript file with all language tools running. One screen refresh is about 16 ms.</p>
  ${table(['File', 'Before, middle', 'Now, middle', 'Before, slowest 5% from', 'Now'], typing.map((row, index) => [`${count(row.lines)} lines`, `${typingBefore[index].median} ms`, `${row.median} ms`, `${typingBefore[index].slow} ms`, `${row.slow} ms`]))}
  <p>Before, the whole file was read again after each letter to mark the current block. Now only the part on screen is read.</p>

  <h2 class="page">Code Map</h2>
  <p>The map reads every project file and draws which files use each other. A separate script read the same import lines and checked that each one is on the map.</p>
  ${table(['Project', 'Files', 'Links found', 'Time', 'Links checked', 'Missing'], map.map((item) => [item.name, count(item.files), count(item.links), `${item.ms} ms`, count(item.checked), item.missing]))}
  <p>The check covers imports with a relative path in JavaScript, TypeScript, Vue and Svelte. Links through path nicknames, packages and automatically loaded components are counted in “Links found” but not checked here. ${total('elsewhere')} more import lines point to files that are not on the map, such as built files and data files.</p>

  <h2>Readable text</h2>
  <p>Contrast says how clearly text stands out from its background, from 1 (invisible) to 21. The web accessibility guideline asks for 4.5 for normal text. Darkmatter raises colours that are too faint.</p>
  ${table(['Text', 'Target', 'Lowest before', 'Lowest now', 'Themes below target before', 'Now'], readability.map((row) => [row.name, row.target, row.before.toFixed(1), row.after.toFixed(1), `${row.low} of ${row.themes}`, `${row.still} of ${row.themes}`]))}
  <figure>
  <h3>Hints in the code, by theme</h3>
  <p class="key"><i style="background:${grey}"></i>before<i style="background:${blue}"></i>now</p>
  ${dots('hints')}
  </figure>

  <h2>Method and limits</h2>
  <ul>
    <li>One computer, on a hidden screen without graphics acceleration. Exact times depend on the machine and what else it is doing.</li>
    <li>The editors do not do the same work: they start different language tools, and extensions differ from person to person. VS Code “with extensions” uses the ones installed on this computer.</li>
    <li>Each editor reports for itself when the file is on screen, so small differences in opening time mean little.</li>
    <li>Memory shared between processes is split between them, so nothing is counted twice.</li>
    <li>Typing times do not include the keyboard, the window or the screen, and they change between runs with what else the computer is doing.</li>
    <li>Processor use while idle was left out, because it changed too much between runs to compare fairly.</li>
    <li>Darkmatter ran in its own window with temporary settings, the default theme and no background image.</li>
    <li>The automatic tests check settings, menus, themes and the Code Map. They do not cover macOS, the Kitty window or debugging in every language.</li>
  </ul>
  <p>To run it again, see “Benchmarks” in the documentation.</p>
</body></html>`

const findBrowser = () => {
  const cache = join(homedir(), '.cache/ms-playwright')
  const downloaded = existsSync(cache)
    ? readdirSync(cache).filter((name) => name.startsWith('chromium_headless_shell')).sort().reverse().map((name) => join(cache, name, 'chrome-headless-shell-linux64/chrome-headless-shell'))
    : []
  const installed = ['chromium', 'google-chrome', 'chromium-browser'].filter((name) => spawnSync('which', [name]).status === 0)
  return [process.env.CHROME, ...installed, ...downloaded.filter(existsSync)].find(Boolean)
}

const browser = findBrowser()
if (!browser) throw new Error('Install Chromium or set CHROME to its path')
const folder = mkdtempSync(join(tmpdir(), 'darkmatter-report-'))
const page = join(folder, 'report.html')
writeFileSync(page, html)
const run = spawnSync(browser, ['--headless', `--user-data-dir=${join(folder, 'profile')}`, '--no-pdf-header-footer', `--print-to-pdf=${output}`, `file://${page}`], { encoding: 'utf8', timeout: 30000 })
rmSync(folder, { recursive: true, force: true })
if (run.status !== 0) throw new Error(run.stderr)
console.log(output)
