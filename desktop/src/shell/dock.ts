import { reactive } from 'vue'
import { act, shell } from './state'

export type Side = 'left' | 'right' | 'top' | 'bottom'

export type Moving =
  | { readonly kind: 'tab'; readonly id: number; readonly label: string }
  | { readonly kind: 'preview'; readonly label: string }

interface Area {
  readonly left: number
  readonly top: number
  readonly width: number
  readonly height: number
}

export const dock = reactive({
  moving: null as Moving | null,
  side: null as Side | null,
  area: null as Area | null,
})

const threshold = 6

export const sideAt = (x: number, y: number, area: Area): Side | null => {
  const across = (x - area.left) / area.width
  const down = (y - area.top) / area.height
  if (across < 0 || across > 1 || down < 0 || down > 1) return null
  const distances: Readonly<Record<Side, number>> = { left: across, right: 1 - across, top: down, bottom: 1 - down }
  let nearest: Side | null = null
  for (const side of ['left', 'right', 'bottom', 'top'] as const) {
    if (distances[side] < 0.3 && (nearest === null || distances[side] < distances[nearest])) nearest = side
  }
  return nearest
}

const finish = (moving: Moving, side: Side) => {
  switch (moving.kind) {
    case 'tab':
      return void act('split', { id: moving.id, side })
    case 'preview':
      if ((shell.previewSide === 'left' || shell.previewSide === 'right') !== (side === 'left' || side === 'right')) shell.previewSize = 0
      shell.previewSide = side
      return
  }
}

export const startDrag = (moving: Moving, start: PointerEvent) => {
  if (start.button !== 0) return
  const workspace = document.querySelector('[data-workspace]')
  if (!(workspace instanceof HTMLElement)) return
  let started = false
  const move = (event: PointerEvent) => {
    if (!started && Math.hypot(event.clientX - start.clientX, event.clientY - start.clientY) < threshold) return
    if (!started) {
      started = true
      const rect = workspace.getBoundingClientRect()
      dock.area = { left: rect.left, top: rect.top, width: rect.width, height: rect.height }
      dock.moving = moving
    }
    if (dock.area) dock.side = sideAt(event.clientX, event.clientY, dock.area)
  }
  const stop = () => {
    window.removeEventListener('pointermove', move)
    window.removeEventListener('pointerup', stop)
    window.removeEventListener('keydown', cancel)
    const moved = dock.moving
    const side = dock.side
    dock.moving = null
    dock.side = null
    dock.area = null
    if (started && moved && side) finish(moved, side)
  }
  const cancel = (event: KeyboardEvent) => {
    if (event.key !== 'Escape') return
    dock.side = null
    stop()
  }
  window.addEventListener('pointermove', move)
  window.addEventListener('pointerup', stop)
  window.addEventListener('keydown', cancel)
}

