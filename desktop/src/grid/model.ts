import type { Attr, Cell, CursorMode } from './events'

export interface Row {
  text: string[]
  hl: Uint32Array
}

export interface Colors {
  fg: number
  bg: number
  sp: number
}

const blankRow = (width: number): Row => ({ text: new Array<string>(width).fill(' '), hl: new Uint32Array(width) })

export const createModel = () => {
  let width = 0
  let height = 0
  let rows: Row[] = []
  const dirty = new Set<number>()
  const attrs = new Map<number, Attr>()
  const colors: Colors = { fg: 0xc0caf5, bg: 0x1a1b26, sp: 0xff0000 }
  const cursor = { row: 0, col: 0, busy: false }
  let modes: readonly CursorMode[] = []
  let modeIndex = 0

  const markAll = () => {
    for (let index = 0; index < height; index += 1) dirty.add(index)
  }

  const resize = (nextWidth: number, nextHeight: number) => {
    rows = Array.from({ length: nextHeight }, (_, index) => {
      const next = blankRow(nextWidth)
      const previous = rows[index]
      if (!previous) return next
      const keep = Math.min(previous.text.length, nextWidth)
      for (let col = 0; col < keep; col += 1) {
        next.text[col] = previous.text[col] ?? ' '
        next.hl[col] = previous.hl[col] ?? 0
      }
      return next
    })
    width = nextWidth
    height = nextHeight
    markAll()
  }

  const clear = () => {
    rows = Array.from({ length: height }, () => blankRow(width))
    markAll()
  }

  const line = (row: number, start: number, cells: readonly Cell[]) => {
    const target = rows[row]
    if (!target) return
    let col = start
    for (const [text, hl, repeat] of cells) {
      for (let count = 0; count < repeat && col < width; count += 1) {
        target.text[col] = text
        target.hl[col] = hl
        col += 1
      }
    }
    dirty.add(row)
  }

  const scroll = (top: number, bot: number, left: number, right: number, count: number) => {
    const copy = (from: number, to: number) => {
      const source = rows[from]
      const target = rows[to]
      if (!source || !target) return
      for (let col = left; col < right; col += 1) {
        target.text[col] = source.text[col] ?? ' '
        target.hl[col] = source.hl[col] ?? 0
      }
    }
    if (count > 0) {
      for (let row = top; row < bot - count; row += 1) copy(row + count, row)
    } else {
      for (let row = bot - 1; row >= top - count; row -= 1) copy(row + count, row)
    }
    for (let row = top; row < bot; row += 1) dirty.add(row)
  }

  return {
    get width() {
      return width
    },
    get height() {
      return height
    },
    get rows(): readonly Row[] {
      return rows
    },
    dirty,
    attrs,
    colors,
    cursor,
    get mode(): CursorMode | undefined {
      return modes[modeIndex]
    },
    setModes: (next: readonly CursorMode[]) => {
      modes = next
    },
    setModeIndex: (index: number) => {
      modeIndex = index
    },
    markAll,
    resize,
    clear,
    line,
    scroll,
  }
}

export type GridModel = ReturnType<typeof createModel>
