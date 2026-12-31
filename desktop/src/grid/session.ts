import { Channel, invoke } from '@tauri-apps/api/core'
import type { Batch, RedrawEvent } from './events'
import { defaultFont, measure, parseGuifont, type Font } from './font'
import { createModel, type GridModel } from './model'
import { createRenderer } from './renderer'
import { trace } from '../trace'
import type { Notice } from '../preview/messages'

export interface FrameTiming {
  readonly received: number
  readonly drawn: number
  readonly sinceInputMs: number | null
}

export interface SessionHooks {
  readonly onNotice?: (notice: Notice) => void
  readonly onFrame?: (timing: FrameTiming) => void
  readonly onTitle?: (title: string) => void
  readonly onCursor?: () => void
}

export const createSession = (canvas: HTMLCanvasElement, container: HTMLElement, hooks: SessionHooks) => {
  const model = createModel()
  const renderer = createRenderer(canvas)
  let font: Font = defaultFont
  let lineSpace = 0
  let attached = false
  let resizeTimer = 0
  let generation = 0
  let requested = { width: 0, height: 0 }

  const fit = () => {
    const { cellWidth, cellHeight } = renderer.metrics
    return {
      width: Math.max(20, Math.floor(container.clientWidth / cellWidth)),
      height: Math.max(5, Math.floor(container.clientHeight / cellHeight)),
    }
  }

  const refit = () => {
    const size = fit()
    trace(`refit attached=${attached} box=${container.clientWidth}x${container.clientHeight} cell=${renderer.metrics.cellWidth.toFixed(2)}x${renderer.metrics.cellHeight} want=${size.width}x${size.height} requested=${requested.width}x${requested.height}`)
    if (!attached || (size.width === requested.width && size.height === requested.height)) return
    requested = size
    void invoke('resize', size)
  }

  const remeasure = async () => {
    const ratio = window.devicePixelRatio || 1
    generation += 1
    const current = generation
    const metrics = await measure(font, lineSpace, ratio)
    if (current !== generation) return
    trace(`remeasure ${font.families.join(',')} ${font.px}px -> ${metrics.cellWidth.toFixed(2)}x${metrics.cellHeight}`)
    renderer.configure(font, metrics, ratio, model.width, model.height)
    model.markAll()
    renderer.render(model)
    hooks.onCursor?.()
    refit()
  }

  const apply = (event: RedrawEvent) => {
    switch (event.kind) {
      case 'grid_resize':
        model.resize(event.width, event.height)
        renderer.configure(font, renderer.metrics, window.devicePixelRatio || 1, event.width, event.height)
        return
      case 'grid_clear':
        model.clear()
        return
      case 'grid_destroy':
        return
      case 'grid_cursor_goto':
        model.cursor.row = event.row
        model.cursor.col = event.col
        return
      case 'grid_scroll':
        model.scroll(event.top, event.bot, event.left, event.right, event.rows)
        return
      case 'grid_line':
        model.line(event.row, event.col, event.cells)
        return
      case 'default_colors':
        if (event.fg >= 0) model.colors.fg = event.fg
        if (event.bg >= 0) model.colors.bg = event.bg
        if (event.sp >= 0) model.colors.sp = event.sp
        document.documentElement.style.background = `#${model.colors.bg.toString(16).padStart(6, '0')}`
        model.markAll()
        return
      case 'hl_attr':
        model.attrs.set(event.id, event.attr)
        return
      case 'mode_info':
        model.setModes(event.modes)
        return
      case 'mode_change':
        model.setModeIndex(event.index)
        return
      case 'option_set':
        if (event.name === 'guifont' && typeof event.value === 'string') {
          const parsed = parseGuifont(event.value)
          if (parsed) {
            font = parsed
            void remeasure()
          }
        }
        if (event.name === 'linespace' && typeof event.value === 'number') {
          lineSpace = event.value
          void remeasure()
        }
        return
      case 'busy_start':
        model.cursor.busy = true
        return
      case 'busy_stop':
        model.cursor.busy = false
        return
      case 'title':
        hooks.onTitle?.(event.title)
        return
    }
  }

  const onBatch = (batch: Batch) => {
    const received = performance.now()
    for (const event of batch.events) apply(event)
    renderer.render(model)
    hooks.onCursor?.()
    hooks.onFrame?.({
      received,
      drawn: performance.now(),
      sinceInputMs: batch.since_input_us === null ? null : batch.since_input_us / 1000,
    })
  }

  const start = async () => {
    const ratio = window.devicePixelRatio || 1
    const metrics = await measure(font, lineSpace, ratio)
    renderer.configure(font, metrics, ratio, 1, 1)
    const channel = new Channel<Batch>()
    channel.onmessage = onBatch
    const notices = new Channel<Notice>()
    notices.onmessage = (notice) => hooks.onNotice?.(notice)
    requested = fit()
    await invoke('attach', { ...requested, onRedraw: channel, onNotice: notices })
    attached = true
    refit()
    new ResizeObserver(() => {
      window.clearTimeout(resizeTimer)
      resizeTimer = window.setTimeout(refit, 40)
    }).observe(container)
  }

  const cellAt = (clientX: number, clientY: number) => {
    const bounds = canvas.getBoundingClientRect()
    const { cellWidth, cellHeight } = renderer.metrics
    return {
      row: Math.min(Math.max(0, Math.floor((clientY - bounds.top) / cellHeight)), Math.max(0, model.height - 1)),
      col: Math.min(Math.max(0, Math.floor((clientX - bounds.left) / cellWidth)), Math.max(0, model.width - 1)),
    }
  }

  return {
    model: model as GridModel,
    get metrics() {
      return renderer.metrics
    },
    get font() {
      return font
    },
    start,
    cellAt,
  }
}

export type Session = ReturnType<typeof createSession>
