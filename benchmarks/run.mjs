import { spawnSync } from 'node:child_process'
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { cpus } from 'node:os'
import { join, relative, resolve } from 'node:path'
import { measureEditors } from './editors.mjs'
import { createHome, root } from './isolated.mjs'
import { measureMap } from './map.mjs'
import { measureTyping } from './typing.mjs'

if (typeof WebSocket === 'undefined') {
  console.error('Benchmarks need Node.js 22 or newer.')
  process.exit(1)
}

const [part, ...values] = process.argv.slice(2)
const output = join(import.meta.dirname, 'results.json')
const results = existsSync(output) ? JSON.parse(readFileSync(output, 'utf8')) : {}
const home = createHome()

const text = (command, args, env) => spawnSync(command, args, { cwd: root, env, encoding: 'utf8' })

const parts = {
  map: () => measureMap(values),
  contrast: () => {
    const file = join(home.folder, 'contrast.json')
    const run = text('nvim', ['--headless', `+luafile ${join(root, 'benchmarks/contrast.lua')}`], { ...home.env, BENCH_OUT: file })
    if (!existsSync(file)) throw new Error(run.stderr)
    return JSON.parse(readFileSync(file, 'utf8'))
  },
  tests: () => {
    const run = text('nvim', ['--headless', '+luafile tests/run.lua'], home.env)
    const [, passed, failed] = /(\d+) passed, (\d+) failed/.exec(run.stdout + run.stderr)
    return { passed: +passed, failed: +failed }
  },
  typing: () => measureTyping(home, values.map(Number)),
  editors: async () => {
    const project = resolve(values[0])
    home.trust(project)
    return { ...results.editors, ...(await measureEditors(home, project, resolve(project, values[1]), values[2])) }
  },
}

if (!parts[part]) {
  console.error(`Usage: node ${relative(process.cwd(), process.argv[1])} map <project ...> | contrast | tests | typing <lines ...> | editors <project> <file> [darkmatter | vscode | vscodeExtensions]`)
  process.exit(1)
}

try {
  results[part] = await parts[part]()
  results.about = {
    date: new Date().toISOString().slice(0, 10),
    neovim: text('nvim', ['--version']).stdout.split('\n')[0].replace('NVIM v', ''),
    vscode: text('code', ['--version']).stdout?.split('\n')[0],
    cpu: cpus()[0].model,
    threads: cpus().length,
  }
  writeFileSync(output, `${JSON.stringify(results, null, 2)}\n`)
  if (part !== 'editors') console.log(part, JSON.stringify(results[part]).slice(0, 1800))
} finally {
  home.remove()
}
