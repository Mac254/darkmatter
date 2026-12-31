import type { Entry } from './state'

interface Glyph {
  readonly icon: string
  readonly color: string
}

const byExtension: Readonly<Record<string, Glyph>> = {
  ts: { icon: '\u{e628}', color: '#3178c6' },
  tsx: { icon: '\u{e7ba}', color: '#3178c6' },
  js: { icon: '\u{e74e}', color: '#e8c547' },
  jsx: { icon: '\u{e7ba}', color: '#61dafb' },
  mjs: { icon: '\u{e74e}', color: '#e8c547' },
  cjs: { icon: '\u{e74e}', color: '#e8c547' },
  vue: { icon: '\u{e6a0}', color: '#42b883' },
  svelte: { icon: '\u{e697}', color: '#ff3e00' },
  astro: { icon: '\u{e6b3}', color: '#ff5d01' },
  html: { icon: '\u{e736}', color: '#e44d26' },
  css: { icon: '\u{e749}', color: '#42a5f5' },
  scss: { icon: '\u{e603}', color: '#cd6799' },
  json: { icon: '\u{e60b}', color: '#cbcb41' },
  md: { icon: '\u{e73e}', color: '#8fa1b3' },
  lua: { icon: '\u{e620}', color: '#51a0cf' },
  rs: { icon: '\u{e7a8}', color: '#dea584' },
  py: { icon: '\u{e73c}', color: '#ffbc03' },
  go: { icon: '\u{e627}', color: '#00add8' },
  toml: { icon: '\u{e6b2}', color: '#9c4221' },
  yaml: { icon: '\u{e6a8}', color: '#cb171e' },
  yml: { icon: '\u{e6a8}', color: '#cb171e' },
  svg: { icon: '\u{f0721}', color: '#ffb13b' },
  png: { icon: '\u{f02e9}', color: '#a074c4' },
  jpg: { icon: '\u{f02e9}', color: '#a074c4' },
  sh: { icon: '\u{e795}', color: '#89e051' },
  lock: { icon: '\u{f023}', color: '#8fa1b3' },
}

const byName: Readonly<Record<string, Glyph>> = {
  'package.json': { icon: '\u{e71e}', color: '#cb3837' },
  '.gitignore': { icon: '\u{e702}', color: '#f14c28' },
  dockerfile: { icon: '\u{f308}', color: '#458ee6' },
  'vite.config.ts': { icon: '\u{e8d7}', color: '#9f7aea' },
}

const fallback: Glyph = { icon: '\u{f15b}', color: 'var(--lovince-color-fg-muted)' }

export const fileGlyph = (entry: Entry, open = false): Glyph => {
  if (entry.folder) return { icon: open ? '\u{f07c}' : '\u{f07b}', color: 'var(--lovince-color-accent)' }
  const name = entry.name.toLowerCase()
  const extension = name.includes('.') ? name.split('.').pop() ?? '' : ''
  return byName[name] ?? byExtension[extension] ?? fallback
}
