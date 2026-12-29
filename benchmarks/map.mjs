import { spawnSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { dirname, join, normalize, resolve } from 'node:path'
import { median, root } from './isolated.mjs'

const endings = ['', '.ts', '.vue', '.js', '.mjs', '.tsx', '.svelte', '.css', '.svelte.ts', '/index.ts', '/index.js', '/index.tsx']
const source = /\.(ts|tsx|js|mjs|vue|svelte)$/
const statement = /(?:from\s*|import\s*\(\s*|^\s*import\s+)["'](\.{1,2}\/[^"'\n]+)["']/gm

const scan = (project) => {
  const began = performance.now()
  const run = spawnSync('nvim', ['--clean', '-l', join(root, 'lua/darkmatter/map/run.lua'), project], { maxBuffer: 2 ** 28 })
  return { ms: performance.now() - began, data: JSON.parse(run.stdout) }
}

const check = (project, { files, edges }) => {
  const known = new Set(files)
  const links = new Set(edges.map(({ from, to }) => `${files[from - 1]}\n${files[to - 1]}`))
  const result = { checked: 0, missing: [], elsewhere: 0 }
  for (const file of files.filter((name) => source.test(name))) {
    const text = readFileSync(join(project, file), 'utf8').replace(/^\s*\/\/.*$/gm, '').replace(/^\s*\/\*[\s\S]*?\*\//gm, '')
    for (const [, spec] of text.matchAll(statement)) {
      const base = normalize(join(dirname(file), spec.split('?')[0]))
      const candidates = [...endings.map((ending) => base + ending), base.replace(/\.js$/, '.ts')]
      const target = candidates.find((name) => known.has(name))
      if (!target) result.elsewhere += 1
      else if (target !== file) {
        result.checked += 1
        if (!links.has(`${file}\n${target}`)) result.missing.push(`${file} -> ${spec}`)
      }
    }
  }
  return result
}

export const measureMap = (projects) =>
  projects.map((path, index) => {
    const project = resolve(path)
    const runs = Array.from({ length: 7 }, () => scan(project)).slice(1)
    const { data } = runs[0]
    const { checked, missing, elsewhere } = check(project, data)
    if (missing.length) console.error(missing.slice(0, 10).join('\n'))
    return {
      name: `Project ${String.fromCharCode(65 + index)}`,
      files: data.files.length,
      links: data.edges.length,
      ms: Math.round(median(runs.map(({ ms }) => ms))),
      checked,
      missing: missing.length,
      elsewhere,
    }
  })
