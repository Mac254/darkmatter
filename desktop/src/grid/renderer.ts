import type { Attr } from './events'
import { cssFont, type Font, type Metrics } from './font'
import type { GridModel, Row } from './model'

const hexCache = new Map<number, string>()

const hex = (color: number): string => {
  let value = hexCache.get(color)
  if (!value) {
    value = `#${color.toString(16).padStart(6, '0')}`
    hexCache.set(color, value)
  }
  return value
}

const plain: Attr = {
  reverse: false,
  bold: false,
  italic: false,
  underline: false,
  undercurl: false,
  strikethrough: false,
}

export interface Resolved {
  readonly fg: number
  readonly bg: number
  readonly sp: number
  readonly attr: Attr
}

export const resolve = (model: GridModel, hl: number): Resolved => {
  const attr = model.attrs.get(hl) ?? plain
  const fg = attr.fg ?? model.colors.fg
  const bg = attr.bg ?? model.colors.bg
  const sp = attr.sp ?? model.colors.sp
  return attr.reverse ? { fg: bg, bg: fg, sp, attr } : { fg, bg, sp, attr }
}

const isAscii = (text: string) => text.length === 1 && text.charCodeAt(0) < 0x80

export const createRenderer = (canvas: HTMLCanvasElement) => {
  const context = canvas.getContext('2d', { alpha: false })
  if (!context) throw new Error('Canvas 2D is not available')
  let metrics: Metrics = { cellWidth: 9, cellHeight: 20, baseline: 15 }
  let font: Font = { families: ['monospace'], px: 16 }
  let ratio = 1
  const fonts = new Map<string, string>()

  const fontFor = (attr: Attr) => {
    const key = `${attr.bold ? 1 : 0}${attr.italic ? 1 : 0}`
    let value = fonts.get(key)
    if (!value) {
      value = cssFont(font, attr.bold, attr.italic)
      fonts.set(key, value)
    }
    return value
  }

  const configure = (nextFont: Font, nextMetrics: Metrics, nextRatio: number, width: number, height: number) => {
    font = nextFont
    metrics = nextMetrics
    ratio = nextRatio
    fonts.clear()
    canvas.width = Math.round(width * metrics.cellWidth * ratio)
    canvas.height = Math.round(height * metrics.cellHeight * ratio)
    canvas.style.width = `${canvas.width / ratio}px`
    canvas.style.height = `${canvas.height / ratio}px`
  }

  const drawDecorations = (style: Resolved, x: number, y: number, span: number) => {
    const { attr } = style
    if (!attr.underline && !attr.undercurl && !attr.strikethrough) return
    const { cellHeight, baseline } = metrics
    const line = Math.max(1, Math.round(ratio)) / ratio
    if (attr.underline) {
      context.fillStyle = hex(attr.sp !== undefined ? style.sp : style.fg)
      context.fillRect(x, y + baseline + line * 2, span, line)
    }
    if (attr.undercurl) {
      context.strokeStyle = hex(style.sp)
      context.lineWidth = line
      context.beginPath()
      const wave = y + Math.min(cellHeight - line * 2, baseline + line * 3)
      for (let step = 0; step <= span; step += 2) {
        const offset = Math.sin(step / 2) * line
        if (step === 0) context.moveTo(x, wave + offset)
        else context.lineTo(x + step, wave + offset)
      }
      context.stroke()
    }
    if (attr.strikethrough) {
      context.fillStyle = hex(style.fg)
      context.fillRect(x, y + cellHeight / 2, span, line)
    }
  }

  const drawRow = (model: GridModel, row: Row, index: number) => {
    const { cellWidth, cellHeight, baseline } = metrics
    const y = index * cellHeight
    const width = row.text.length
    context.fillStyle = hex(model.colors.bg)
    context.fillRect(0, y, width * cellWidth, cellHeight)

    let start = 0
    while (start < width) {
      const hl = row.hl[start] ?? 0
      let end = start + 1
      while (end < width && row.hl[end] === hl) end += 1
      const style = resolve(model, hl)
      const x = start * cellWidth
      const span = (end - start) * cellWidth
      if (style.bg !== model.colors.bg) {
        context.fillStyle = hex(style.bg)
        context.fillRect(x, y, span, cellHeight)
      }
      context.fillStyle = hex(style.fg)
      context.font = fontFor(style.attr)
      let run = ''
      let runStart = start
      const flush = (until: number) => {
        if (run.trim().length > 0) context.fillText(run, runStart * cellWidth, y + baseline)
        run = ''
        runStart = until
      }
      for (let col = start; col < end; col += 1) {
        const text = row.text[col] ?? ' '
        if (isAscii(text)) {
          if (run.length === 0) runStart = col
          run += text
          continue
        }
        flush(col)
        if (text.length > 0) {
          context.save()
          context.beginPath()
          const cells = row.text[col + 1] === '' ? 2 : 1
          context.rect(col * cellWidth, y, cellWidth * cells, cellHeight)
          context.clip()
          context.fillText(text, col * cellWidth, y + baseline)
          context.restore()
        }
        runStart = col + 1
      }
      flush(end)
      drawDecorations(style, x, y, span)
      start = end
    }
  }

  const render = (model: GridModel) => {
    if (model.dirty.size === 0) return
    context.setTransform(ratio, 0, 0, ratio, 0, 0)
    context.textBaseline = 'alphabetic'
    for (const index of model.dirty) {
      const row = model.rows[index]
      if (row) drawRow(model, row, index)
    }
    model.dirty.clear()
  }

  return {
    get metrics() {
      return metrics
    },
    configure,
    render,
  }
}

export type Renderer = ReturnType<typeof createRenderer>

export { hex }
