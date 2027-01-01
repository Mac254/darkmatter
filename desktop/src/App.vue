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
import ActivityRail from './shell/ActivityRail.vue'
import CommandPalette from './shell/CommandPalette.vue'
import Explorer from './shell/Explorer.vue'
import GitPanel from './shell/GitPanel.vue'
import PathBar from './shell/PathBar.vue'
import ReviewBar from './shell/ReviewBar.vue'
import StatusBar from './shell/StatusBar.vue'
import TabBar from './shell/TabBar.vue'
import TitleBar from './shell/TitleBar.vue'
import Welcome from './shell/Welcome.vue'
import { reveal } from './shell/files'
import { keepLayout } from './shell/layout'
import { readExtensions } from './shell/extensions'
import ExtensionsPanel from './shell/ExtensionsPanel.vue'
import DropZones from './shell/DropZones.vue'
import ToolBar from './shell/ToolBar.vue'
import { startTour, tour } from './shell/tour'
import { startDrag } from './shell/dock'
import { onGallery, onGalleryFont, onGalleryFonts, onGalleryTheme } from './shell/gallery'
import { act, applyLook, applyTheme, isLook, focusEditor, readCommands, readCursor, readState, readTheme, shell } from './shell/state'
import { enableTrace, trace } from './trace'

const MarkdownPreview = defineAsyncComponent(() => import('./preview/MarkdownPreview.vue'))
const AppPreview = defineAsyncComponent(() => import('./preview/AppPreview.vue'))
const Gallery = defineAsyncComponent(() => import('./shell/Gallery.vue'))
const WindowTour = defineAsyncComponent(() => import('./shell/WindowTour.vue'))

const container = ref<HTMLDivElement>()
keepLayout()

const previewAcross = computed(() => shell.previewSide === 'left' || shell.previewSide === 'right')
const previewStyle = computed(() => (shell.previewSize > 0 ? { flexBasis: `min(${shell.previewSize}px, 75%)` } : {}))

const resizePreview = (start: PointerEvent) => {
  const handle = start.currentTarget
  const workspace = document.querySelector('[data-workspace]')
  if (!(handle instanceof HTMLElement) || !(workspace instanceof HTMLElement)) return
  handle.setPointerCapture(start.pointerId)
  const move = (event: PointerEvent) => {
    const area = workspace.getBoundingClientRect()
    const sizes = { right: area.right - event.clientX, left: event.clientX - area.left, bottom: area.bottom - event.clientY, top: event.clientY - area.top }
    const limit = (previewAcross.value ? area.width : area.height) * 0.75
    shell.previewSize = Math.round(Math.min(Math.max(sizes[shell.previewSide], 200), limit))
  }
  const stop = () => {
    handle.removeEventListener('pointermove', move)
    handle.removeEventListener('pointerup', stop)
  }
  handle.addEventListener('pointermove', move)
  handle.addEventListener('pointerup', stop)
}

const resizeSidebar = (start: PointerEvent) => {
  const handle = start.currentTarget
  if (!(handle instanceof HTMLElement)) return
  handle.setPointerCapture(start.pointerId)
  const origin = start.clientX - shell.width
  const move = (event: PointerEvent) => {
    shell.width = Math.min(Math.max(event.clientX - origin, 180), Math.min(560, window.innerWidth * 0.5))
  }
  const stop = () => {
    handle.removeEventListener('pointermove', move)
    handle.removeEventListener('pointerup', stop)
  }
  handle.addEventListener('pointermove', move)
  handle.addEventListener('pointerup', stop)
}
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

const closeMap = () => {
  app.value = undefined
  void act('close_map')
}

const onApp = (payload: unknown) => {
  const message = readAppMessage(payload)
  if (!message) return trace(`ignored app message ${JSON.stringify(payload).slice(0, 200)}`)
  if (message.kind === 'close') {
    if (!message.url || app.value?.url === message.url) app.value = undefined
    return
  }
  preview.value = undefined
  app.value = message
}

const onUi = (payload: unknown) => {
  const kind = typeof payload === 'object' && payload !== null && 'kind' in payload ? payload.kind : null
  if (kind === 'state') {
    const state = readState(payload)
    if (state) shell.state = state
  } else if (kind === 'theme') {
    const theme = readTheme(payload)
    if (theme) applyTheme(theme)
  } else if (kind === 'cursor') {
    const cursor = readCursor(payload)
    if (cursor) shell.cursor = cursor
  } else if (kind === 'commands') {
    shell.commands = readCommands(payload)
  } else if (kind === 'look') {
    const name = typeof payload === 'object' && payload !== null && 'name' in payload ? payload.name : null
    if (isLook(name)) applyLook(name)
  } else if (kind === 'gallery') {
    onGallery(payload)
  } else if (kind === 'gallery_fonts') {
    onGalleryFonts(payload)
  } else if (kind === 'gallery_font') {
    onGalleryFont(payload)
  } else if (kind === 'gallery_theme') {
    onGalleryTheme(payload)
  } else if (kind === 'relaunch') {
    const root = typeof payload === 'object' && payload !== null && 'root' in payload && typeof payload.root === 'string' ? payload.root : ''
    void invoke('relaunch', { root })
  } else if (kind === 'tour') {
    startTour()
  } else if (kind === 'extensions') {
    readExtensions(payload)
  }
}

const onNotice = (notice: Notice) => {
  if (notice.name === 'ui') return onUi(notice.payload)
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

const ownsKeys = (event: KeyboardEvent) => {
  const target = event.target
  if (!(target instanceof Element)) return false
  if (target.closest('input, textarea, select, [contenteditable], [data-ui-keys]')) return true
  if (tour.wanted && document.querySelector('.journey-root')) return true
  if (target.closest('[role="tree"]')) {
    if (event.key !== 'Escape') return true
    focusEditor()
    return true
  }
  if (target.closest('button, [role="tab"]')) {
    if (['Enter', ' ', 'Tab'].includes(event.key)) return true
    focusEditor()
  }
  return false
}

const onKeydown = (event: KeyboardEvent) => {
  if (event.ctrlKey && event.altKey && event.key === 'F12') {
    showStats.value = !showStats.value
    event.preventDefault()
    return
  }
  const lower = event.key.toLowerCase()
  if (event.key === 'F1' || (event.ctrlKey && event.shiftKey && lower === 'p')) {
    event.preventDefault()
    shell.palette = true
    return
  }
  if (event.ctrlKey && event.shiftKey && (lower === 'g' || lower === 'x')) {
    event.preventDefault()
    shell.view = lower === 'g' ? 'git' : 'extensions'
    shell.sidebar = true
    return
  }
  if (event.ctrlKey && event.shiftKey && lower === 'e') {
    event.preventDefault()
    const path = shell.state?.file.path
    if (path) void reveal(path)
    return
  }
  if (event.altKey && !event.ctrlKey && (event.key === 'ArrowLeft' || event.key === 'ArrowRight')) {
    event.preventDefault()
    void act(event.key === 'ArrowLeft' ? 'back' : 'forward')
    return
  }
  if (event.ctrlKey && !event.shiftKey && !event.altKey && lower === 'b') {
    event.preventDefault()
    shell.sidebar = !shell.sidebar
    return
  }
  if (shell.palette || ownsKeys(event)) return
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
  focusEditor()
  dragging = button
  sendMouse(event, button, 'press')
}

let hoverCell = ''

const onMouseMove = (event: MouseEvent) => {
  if (dragging) return sendMouse(event, dragging, 'drag')
  const current = session.value
  if (!current) return
  const { row, col } = current.cellAt(event.clientX, event.clientY)
  const cell = `${row}:${col}`
  if (cell === hoverCell) return
  hoverCell = cell
  sendMouse(event, 'move', 'hover')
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

const blockPageMenu = (event: MouseEvent) => {
  const target = event.target
  if (target instanceof HTMLElement && target.closest('input, textarea, [contenteditable="true"]')) return
  event.preventDefault()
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
  window.addEventListener('contextmenu', blockPageMenu)
  try {
    const options = await invoke<{ bench: boolean; trace: boolean }>('launch_options')
    enableTrace(options.trace)
    await current.start()
    void act('ready')
    if (options.bench) void bench.run()
  } catch (reason) {
    error.value = String(reason)
  }
})

const workspaceLayout: Readonly<Record<string, string>> = {
  right: 'flex-row',
  left: 'flex-row-reverse',
  top: 'flex-col-reverse',
  bottom: 'flex-col',
}

const handlePlace: Readonly<Record<string, string>> = {
  right: 'inset-y-0 -left-[3px] w-1.5 cursor-col-resize',
  left: 'inset-y-0 -right-[3px] w-1.5 cursor-col-resize',
  bottom: 'inset-x-0 -top-[3px] h-1.5 cursor-row-resize',
  top: 'inset-x-0 -bottom-[3px] h-1.5 cursor-row-resize',
}
</script>

<template>
  <div class="flex h-full flex-col">
    <TitleBar />
    <ToolBar />
    <div class="flex min-h-0 flex-1" data-glass="row">
      <div class="contents" data-glass="side">
        <ActivityRail />
        <template v-if="shell.state">
          <aside v-show="shell.sidebar" class="min-w-0 flex-none border-r border-border" :style="{ width: `${shell.width}px` }">
            <Explorer v-show="shell.view === 'files'" />
            <GitPanel v-if="shell.view === 'git'" />
            <ExtensionsPanel v-if="shell.view === 'extensions'" />
          </aside>
          <div
            v-show="shell.sidebar"
            class="z-3 -mr-0.5 -ml-[3px] w-[5px] flex-none cursor-col-resize hover:bg-primary/60 active:bg-primary/60"
            role="separator"
            aria-orientation="vertical"
            aria-label="Resize the file list"
            @pointerdown.prevent="resizeSidebar"
            @dblclick="shell.width = 260"
          />
        </template>
      </div>
      <main class="flex min-w-0 flex-1 flex-col" data-glass="content">
        <TabBar v-if="shell.state && !shell.state.welcome" />
        <PathBar />
        <ReviewBar />
        <div data-workspace class="flex min-h-0 flex-1" :class="workspaceLayout[shell.previewSide]">
          <div ref="container" class="relative h-full min-w-0 flex-1 cursor-text select-none overflow-hidden" @mousedown="onMouseDown" @mousemove="onMouseMove" @wheel="onWheel" @contextmenu.prevent>
            <canvas ref="canvas" class="block" />
            <div
              v-show="cursor.visible"
              class="pointer-events-none absolute top-0 left-0 overflow-hidden whitespace-pre"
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
            <Welcome v-if="shell.state?.welcome" />
            <p v-if="error" class="absolute inset-x-4 bottom-4 rounded-md bg-destructive-subtle px-4 py-3 text-sm text-destructive-ink">{{ error }}</p>
            <div v-if="showStats" class="pointer-events-none absolute top-2 right-2 rounded-md bg-black/70 px-2.5 py-1.5 font-mono text-xs text-white">
              key to drawn · median {{ stats.median }} ms · 95% {{ stats.slow }} ms · {{ stats.count }} keys
            </div>
          </div>
          <div v-if="preview || app" class="relative flex min-h-0 min-w-0 flex-col" :class="previewAcross ? (preview?.buffer === 0 ? 'basis-[clamp(480px,60%,1100px)] grow-0 shrink-0' : 'basis-[clamp(320px,42%,760px)] grow-0 shrink-0') : 'basis-[clamp(200px,40%,560px)] grow-0 shrink-0'" :style="previewStyle">
            <div
              class="absolute z-3 hover:bg-primary" :class="handlePlace[shell.previewSide]"
              role="separator"
              :aria-orientation="previewAcross ? 'vertical' : 'horizontal'"
              aria-label="Resize the preview"
              @pointerdown.prevent="resizePreview"
              @dblclick="shell.previewSize = 0"
            />
            <div class="flex h-[18px] flex-none cursor-grab select-none items-center justify-center gap-1.5 bg-muted font-sans text-[11px] text-muted-foreground hover:text-foreground" @pointerdown.prevent="startDrag({ kind: 'preview', label: 'Preview' }, $event)">
              <span aria-hidden="true">⠿</span>Drag to move the preview
            </div>
            <MarkdownPreview
              v-if="preview"
              class="min-h-0 min-w-0 flex-1"
              :text="preview.text"
              :path="preview.path"
              :line="preview.line"
              :theme="preview.theme"
              :guide="preview.buffer === 0"
              :library="preview.library"
            />
            <AppPreview
              v-else-if="app"
              class="min-h-0 min-w-0 flex-1"
              :url="app.url"
              :root="app.root"
              :title="app.title"
              @failed="(message) => (error = message)"
              @close="closeMap"
            />
          </div>
        </div>
      </main>
    </div>
    <StatusBar />
    <CommandPalette />
    <Gallery />
    <DropZones />
    <WindowTour v-if="tour.wanted" />
  </div>
</template>
