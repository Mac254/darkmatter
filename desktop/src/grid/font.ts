export interface Font {
  readonly families: readonly string[]
  readonly px: number
}

export interface Metrics {
  readonly cellWidth: number
  readonly cellHeight: number
  readonly baseline: number
}

export const defaultFont: Font = { families: ['JetBrainsMono Nerd Font'], px: 16 }

const pointsToPx = 4 / 3

export const parseGuifont = (value: string): Font | null => {
  const [names = '', ...options] = value.split(':')
  const families = names
    .split(',')
    .map((name) => name.trim().replaceAll('_', ' '))
    .filter((name) => name.length > 0)
  if (families.length === 0) return null
  const height = options.find((option) => option.startsWith('h'))
  const points = height ? Number.parseFloat(height.slice(1)) : Number.NaN
  return { families, px: Number.isFinite(points) ? Math.round(points * pointsToPx) : defaultFont.px }
}

export const cssFont = (font: Font, bold = false, italic = false): string =>
  `${italic ? 'italic ' : ''}${bold ? 'bold ' : ''}${font.px}px ${font.families.map((name) => `"${name}"`).join(', ')}, monospace`

export const measure = async (font: Font, lineSpace: number, ratio: number): Promise<Metrics> => {
  const primary: Font = { families: font.families.slice(0, 1), px: font.px }
  await Promise.allSettled([cssFont(font), cssFont(font, true), cssFont(primary)].map((css) => document.fonts.load(css)))
  const context = document.createElement('canvas').getContext('2d')
  if (!context) return { cellWidth: font.px * 0.6, cellHeight: font.px * 1.3, baseline: font.px }
  context.font = cssFont(primary)
  const sample = context.measureText('M')
  const ascent = sample.fontBoundingBoxAscent || font.px * 0.8
  const descent = sample.fontBoundingBoxDescent || font.px * 0.2
  const snap = (value: number) => Math.max(1, Math.round(value * ratio)) / ratio
  const cellHeight = snap(ascent + descent + lineSpace)
  return {
    cellWidth: sample.width,
    cellHeight,
    baseline: snap(ascent + lineSpace / 2),
  }
}
