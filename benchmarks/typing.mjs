import { spawnSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { median } from './isolated.mjs'

export const sample = (lines) => {
  const blocks = ['export interface Item { id: number; name: string; price: number; tags: string[] }', '', 'export const start = (items: Item[]) => {', '  ', '  return items', '}', '']
  for (let index = 0; blocks.length < lines; index += 1) {
    blocks.push(
      `export const total${index} = (items: Item[], limit = ${index}) => {`,
      '  const chosen = items.filter((item) => item.price > limit && item.tags.length > 0)',
      '  const labels = chosen.map((item) => `${item.name}: ${item.price.toFixed(2)}`)',
      '  if (labels.length === 0) return { labels: [], sum: 0 }',
      '  return { labels, sum: chosen.reduce((sum, item) => sum + item.price, 0) }',
      '}',
      '',
    )
  }
  return blocks.join('\n')
}

export const measureTyping = (home, sizes) => {
  const project = join(home.folder, 'sample')
  mkdirSync(project)
  home.trust(project)
  writeFileSync(join(project, 'package.json'), '{ "name": "sample" }')
  writeFileSync(join(project, 'tsconfig.json'), '{ "compilerOptions": { "strict": true, "target": "es2022" } }')
  return sizes.map((lines) => {
    const file = join(project, `sample-${lines}.ts`)
    const output = join(home.folder, 'typing.json')
    writeFileSync(file, sample(lines))
    const run = spawnSync('nvim', ['--clean', '-l', join(import.meta.dirname, 'typing.lua'), file, output, join(import.meta.dirname, 'watcher.lua')], { env: home.env, encoding: 'utf8', timeout: 60000 })
    if (run.status !== 0) throw new Error(run.stderr)
    const times = JSON.parse(readFileSync(output, 'utf8')).sort((a, b) => a - b)
    return { lines, letters: times.length, median: +median(times).toFixed(1), slow: +times[Math.floor(times.length * 0.95)].toFixed(1), slowest: +times.at(-1).toFixed(1) }
  })
}
