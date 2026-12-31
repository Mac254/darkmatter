import { spawnSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createHome, median } from '../../benchmarks/isolated.mjs'
import { sample } from '../../benchmarks/typing.mjs'

const binary = resolve(import.meta.dirname, '../target/release/darkmatter-desktop')
const sizes = process.argv.slice(2).map(Number).filter((size) => size > 0)

if (!existsSync(binary)) {
  console.error('Build the window first: bun run tauri build --no-bundle')
  process.exit(1)
}

const summary = (values) => {
  const sorted = [...values].sort((a, b) => a - b)
  return {
    median: +median(sorted).toFixed(1),
    slow: +(sorted[Math.floor(sorted.length * 0.95)] ?? 0).toFixed(1),
    slowest: +(sorted.at(-1) ?? 0).toFixed(1),
  }
}

const home = createHome()
try {
  const project = join(home.folder, 'sample')
  mkdirSync(project)
  writeFileSync(join(project, 'package.json'), '{ "name": "sample" }')
  writeFileSync(join(project, 'tsconfig.json'), '{ "compilerOptions": { "strict": true, "target": "es2022" } }')
  home.trust(project)
  const rows = (sizes.length > 0 ? sizes : [400, 10000, 30000]).map((lines) => {
    const file = join(project, `sample-${lines}.ts`)
    const output = join(home.folder, `window-${lines}.json`)
    writeFileSync(file, sample(lines))
    const run = spawnSync(binary, ['-n', '-i', 'NONE', '+4', file], {
      cwd: project,
      env: { ...home.env, DARKMATTER_BENCH_OUT: output },
      encoding: 'utf8',
      timeout: 120000,
    })
    if (!existsSync(output)) throw new Error(`No result for ${lines} lines\n${run.stderr}`)
    const letters = JSON.parse(readFileSync(output, 'utf8')).letters
    const answered = letters.filter((letter) => letter !== null)
    const withNvim = answered.filter((letter) => letter.nvim !== null)
    return {
      lines,
      letters: letters.length,
      unanswered: letters.length - answered.length,
      total: summary(answered.map((letter) => letter.total)),
      nvim: summary(withNvim.map((letter) => letter.nvim)),
      window: summary(withNvim.map((letter) => letter.total - letter.nvim)),
      draw: summary(answered.map((letter) => letter.draw)),
    }
  })
  console.table(
    rows.map((row) => ({
      lines: row.lines,
      letters: `${row.letters - row.unanswered}/${row.letters}`,
      'key to drawn (median)': row.total.median,
      'key to drawn (95%)': row.total.slow,
      'nvim (median)': row.nvim.median,
      'window adds (median)': row.window.median,
      'window adds (95%)': row.window.slow,
      'canvas draw (median)': row.draw.median,
    })),
  )
  writeFileSync(resolve(import.meta.dirname, 'results.json'), `${JSON.stringify({ measured: new Date().toISOString(), rows }, null, 2)}\n`)
} finally {
  home.remove()
}
