<script setup lang="ts">
import { invoke } from '@tauri-apps/api/core'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { computed, defineAsyncComponent, onMounted, reactive, ref, shallowRef } from 'vue'
import { createBench } from './bench'
import { cssFont } from './grid/font'
import { mouseModifier, toNvimKey } from './grid/keys'
import { hex, resolve } from './grid/renderer'
import { createSession, type FrameTiming, type Session } from './grid/session'
import { readAppMessage, readPreviewMessage, type AppMessage, type Notice, type PreviewMessage } from './preview/messages'
import { enableTrace, trace } from './trace'

const MarkdownPreview = defineAsyncComponent(() => import('./preview/MarkdownPreview.vue'))
const AppPreview = defineAsyncComponent(() => import('./preview/AppPreview.vue'))

const container = ref<HTMLDivElement>()
const canvas = ref<HTMLCanvasElement>()
const session = shallowRef<Session>()
const error = ref('')
const showStats = ref(false)
const cursor = reactive({ left: 0, top: 0, width: 0, height: 0, text: '', fg: '', bg: '', visible: false })
const recent = reactive<number[]>([])
const preview = shallowRef<Extract<PreviewMessage, { kind: 'markdown' }>>()
const app = shallowRef<Extract<AppMessage, { kind: 'open' }>>()
let keyAt = 0

const median = (values: readonly number[]) => {
  if (values.length === 0) return 0
  const sorted = [...values].sort((a, b) => a - b)
  return sorted[Math.floor(sorted.length / 2)] ?? 0
}

const stats = computed(() => ({
  median: median(recent).toFixed(1),
  slow: ([...recent].sort((a, b) => a - b)[Math.floor(recent.length * 0.95)] ?? 0).toFixed(1),
  count: recent.length,
}))

const cursorFont = computed(() => {
  const current = session.value
  return current ? cssFont(current.font) : undefined
})

const placeCursor = () => {
  const current = session.value
  if (!current) return
  const { model, metrics } = current
  const { row, col, busy } = model.cursor
  const mode = model.mode
  const style = resolve(model, mode?.attr ?? 0)
  const usesDefault = !mode?.attr
  const percentage = (mode?.percentage ?? 100) / 100
  const shape = mode?.shape ?? 'block'
  cursor.visible = !busy
  cursor.left = col * metrics.cellWidth
  cursor.top = row * metrics.cellHeight
  cursor.width = shape === 'vertical' ? Math.max(1, metrics.cellWidth * percentage) : metrics.cellWidth
  cursor.height = shape === 'horizontal' ? Math.max(1, metrics.cellHeight * percentage) : metrics.cellHeight
  if (shape === 'horizontal') cursor.top += metrics.cellHeight - cursor.height
  cursor.bg = hex(usesDefault ? model.colors.fg : style.bg)
  cursor.fg = hex(usesDefault ? model.colors.bg : style.fg)
  cursor.text = shape === 'block' ? (model.rows[row]?.text[col] ?? '') : ''
}

const onApp = (payload: unknown) => {
  const message = readAppMessage(payload)
  if (!message) return trace(`ignored app message ${JSON.stringify(payload).slice(0, 200)}`)
  if (message.kind === 'close') {
    app.value = undefined
    return
  }
  preview.value = undefined
  app.value = message
}

const onNotice = (notice: Notice) => {
  if (notice.name === 'app') return onApp(notice.payload)
  if (notice.name !== 'preview') return
  const message = readPreviewMessage(notice.payload)
  if (!message) return trace(`ignored preview message ${JSON.stringify(notice.payload).slice(0, 200)}`)
  switch (message.kind) {
    case 'markdown':
      app.value = undefined
      preview.value = message
      return
    case 'scroll':
      if (preview.value?.buffer === message.buffer) preview.value = { ...preview.value, line: message.line }
      return
    case 'close':
      preview.value = undefined
      return
  }
}

const bench = createBench()

const onFrame = (timing: FrameTiming) => {
  bench.onFrame(timing)
  if (keyAt > 0 && timing.sinceInputMs !== null) {
    recent.push(timing.drawn - keyAt)
    if (recent.length > 200) recent.shift()
    keyAt = 0
  }
}

const onKeydown = (event: KeyboardEvent) => {
  if (event.ctrlKey && event.altKey && event.key === 'F12') {
    showStats.value = !showStats.value
    event.preventDefault()
    return
  }
  trace(`keydown key=${JSON.stringify(event.key)} composing=${event.isComposing}`)
  if (event.isComposing) return
  const keys = toNvimKey(event)
  if (keys === null) return
  event.preventDefault()
  keyAt = performance.now()
  void invoke('input', { keys })
}

const buttons = ['left', 'middle', 'right'] as const
let dragging: (typeof buttons)[number] | null = null
let wheelRest = 0

const sendMouse = (event: MouseEvent, button: string, action: string) => {
  const current = session.value
  if (!current) return
  const { row, col } = current.cellAt(event.clientX, event.clientY)
  void invoke('mouse', { mouse: { button, action, modifier: mouseModifier(event), row, col } })
}

const onMouseDown = (event: MouseEvent) => {
  const button = buttons[event.button]
  if (!button) return
  dragging = button
  sendMouse(event, button, 'press')
}

const onMouseMove = (event: MouseEvent) => {
  if (dragging) sendMouse(event, dragging, 'drag')
}

const onMouseUp = (event: MouseEvent) => {
  if (!dragging) return
  sendMouse(event, dragging, 'release')
  dragging = null
}

const onWheel = (event: WheelEvent) => {
  event.preventDefault()
  const current = session.value
  if (!current) return
  wheelRest += event.deltaMode === 1 ? event.deltaY : event.deltaY / current.metrics.cellHeight
  while (Math.abs(wheelRest) >= 1) {
    sendMouse(event, 'wheel', wheelRest > 0 ? 'down' : 'up')
    wheelRest -= Math.sign(wheelRest)
  }
}

onMounted(async () => {
  if (!canvas.value || !container.value) return
  const current = createSession(canvas.value, container.value, {
    onFrame,
    onCursor: placeCursor,
    onTitle: (title) => void getCurrentWindow().setTitle(title),
    onNotice,
  })
  session.value = current
  window.addEventListener('keydown', onKeydown)
  window.addEventListener('mouseup', onMouseUp)
  try {
    const options = await invoke<{ bench: boolean; trace: boolean }>('launch_options')
    enableTrace(options.trace)
    await current.start()
    if (options.bench) void bench.run()
  } catch (reason) {
    error.value = String(reason)
  }
})
</script>

<template>
  <div class="window">
  <div ref="container" class="stage" @mousedown="onMouseDown" @mousemove="onMouseMove" @wheel="onWheel" @contextmenu.prevent>
    <canvas ref="canvas" />
    <div
      v-show="cursor.visible"
      class="cursor"
      :style="{
        transform: `translate(${cursor.left}px, ${cursor.top}px)`,
        width: `${cursor.width}px`,
        height: `${cursor.height}px`,
        lineHeight: `${cursor.height}px`,
        background: cursor.bg,
        color: cursor.fg,
        font: cursorFont,
      }"
    >{{ cursor.text }}</div>
    <p v-if="error" class="error">{{ error }}</p>
    <div v-if="showStats" class="stats">
      key to drawn · median {{ stats.median }} ms · 95% {{ stats.slow }} ms · {{ stats.count }} keys
    </div>
  </div>
  <MarkdownPreview
    v-if="preview"
    class="side"
    :text="preview.text"
    :path="preview.path"
    :line="preview.line"
    :theme="preview.theme"
  />
  <AppPreview v-else-if="app" class="side" :url="app.url" :root="app.root" @failed="(message) => (error = message)" />
  </div>
</template>

<style>
html,
body,
#app {
  margin: 0;
  height: 100%;
  overflow: hidden;
  background: #1a1b26;
}

.window {
  display: flex;
  height: 100%;
}

.side {
  flex: 0 0 clamp(320px, 42%, 760px);
}

.stage {
  position: relative;
  flex: 1;
  min-width: 0;
  height: 100%;
  overflow: hidden;
  cursor: text;
  user-select: none;
}

canvas {
  display: block;
}

.cursor {
  position: absolute;
  top: 0;
  left: 0;
  pointer-events: none;
  overflow: hidden;
  white-space: pre;
}

.error {
  position: absolute;
  inset: auto 16px 16px;
  margin: 0;
  padding: 12px 16px;
  border-radius: 8px;
  background: #3b1d24;
  color: #ffd6dc;
  font: 14px system-ui, sans-serif;
}

.stats {
  position: absolute;
  top: 8px;
  right: 8px;
  padding: 6px 10px;
  border-radius: 6px;
  background: rgb(0 0 0 / 0.7);
  color: #fff;
  font: 12px ui-monospace, monospace;
  pointer-events: none;
}
</style>
