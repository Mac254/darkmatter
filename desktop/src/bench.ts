import { invoke } from '@tauri-apps/api/core'
import type { FrameTiming } from './grid/session'

const words = 'const total = items.filter(chosen).length; return price '
const count = 3 * words.length

export interface LetterTiming {
  readonly total: number
  readonly nvim: number | null
  readonly draw: number
}

const wait = (ms: number) => new Promise<void>((resolve) => window.setTimeout(resolve, ms))

export const createBench = () => {
  let waiting: ((timing: FrameTiming) => void) | null = null

  const onFrame = (timing: FrameTiming) => {
    if (!waiting || timing.sinceInputMs === null) return
    const resolve = waiting
    waiting = null
    resolve(timing)
  }

  const letter = (key: string, timeout: number) =>
    new Promise<LetterTiming | null>((resolve) => {
      const began = performance.now()
      const timer = window.setTimeout(() => {
        waiting = null
        resolve(null)
      }, timeout)
      waiting = (timing) => {
        window.clearTimeout(timer)
        resolve({ total: timing.drawn - began, nvim: timing.sinceInputMs, draw: timing.drawn - timing.received })
      }
      void invoke('input', { keys: key === ' ' ? '<Space>' : key })
    })

  const run = async () => {
    await wait(15000)
    await invoke('input', { keys: 'A' })
    await wait(1500)
    const letters: (LetterTiming | null)[] = []
    for (let index = 1; index <= count; index += 1) {
      const key = words[(index - 1) % words.length] ?? ' '
      const pause = 90 + (index % 7) * 9
      const started = performance.now()
      letters.push(await letter(key, pause * 4))
      await wait(Math.max(0, pause - (performance.now() - started)))
    }
    await wait(500)
    await invoke('input', { keys: '<Esc>' })
    await wait(300)
    await invoke('save_bench', { results: { letters } })
  }

  return { onFrame, run }
}
