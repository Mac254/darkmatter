<script setup lang="ts">
import { invoke } from '@tauri-apps/api/core'
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { run } from '../shell/state'

const props = defineProps<{
  readonly url: string
  readonly root: string
}>()

const emit = defineEmits<{ failed: [message: string] }>()

const body = ref<HTMLElement>()
const opened = ref(false)
let observer: ResizeObserver | undefined
let frame = 0

const bounds = () => {
  const rect = body.value?.getBoundingClientRect()
  return rect ? { x: rect.left, y: rect.top, width: rect.width, height: rect.height } : null
}

const open = async () => {
  const area = bounds()
  if (!area) return
  try {
    await invoke('app_open', { url: props.url, bounds: area })
    opened.value = true
  } catch (reason) {
    emit('failed', String(reason))
  }
}

const place = () => {
  cancelAnimationFrame(frame)
  frame = requestAnimationFrame(() => {
    const area = bounds()
    if (area && opened.value) void invoke('app_bounds', { bounds: area })
  })
}

const reload = () => void invoke('app_reload')

const address = () => {
  const url = new URL(props.url)
  return `${url.host}${url.pathname === '/' ? '' : url.pathname}`
}

onMounted(() => {
  void open()
  observer = new ResizeObserver(place)
  if (body.value) observer.observe(body.value)
  window.addEventListener('resize', place)
})

watch(() => props.url, open)

onBeforeUnmount(() => {
  observer?.disconnect()
  window.removeEventListener('resize', place)
  cancelAnimationFrame(frame)
  void invoke('app_close')
})
</script>

<template>
  <aside class="app-preview" aria-label="App preview">
    <header class="app-bar">
      <span class="app-dot" aria-hidden="true" />
      <span class="app-address" :title="url">{{ address() }}</span>
      <span class="app-hint">Alt+click opens the code</span>
      <button type="button" class="app-button" title="Reload" aria-label="Reload the app" @click="reload">↻</button>
      <button type="button" class="app-button" title="Close the preview (Space c w)" aria-label="Close the preview" @click="run('View', 'App Preview')">×</button>
    </header>
    <div ref="body" class="app-body">
      <p v-if="!opened" class="app-wait">Opening {{ address() }}…</p>
    </div>
  </aside>
</template>

<style>
.app-preview {
  display: flex;
  flex-direction: column;
  min-width: 0;
  background: #16161e;
  color: #c0caf5;
  border-left: 1px solid #2a2e42;
  cursor: auto;
}

.app-bar {
  display: flex;
  align-items: center;
  gap: 10px;
  height: 34px;
  padding: 0 8px 0 14px;
  border-bottom: 1px solid #2a2e42;
  font: 500 12px/1 system-ui, sans-serif;
}

.app-dot {
  flex: none;
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #9ece6a;
}

.app-address {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-family: ui-monospace, monospace;
}

.app-hint {
  flex: none;
  color: #8189ab;
}

.app-button {
  display: grid;
  place-items: center;
  width: 26px;
  height: 26px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: inherit;
  font: 15px/1 system-ui, sans-serif;
  cursor: pointer;
}

.app-button:hover {
  background: #2a2e42;
}

.app-button:focus-visible {
  outline: 2px solid #7aa2f7;
  outline-offset: 1px;
}

.app-body {
  position: relative;
  flex: 1;
  background: #fff;
}

.app-wait {
  position: absolute;
  inset: 0;
  display: grid;
  place-items: center;
  margin: 0;
  background: #16161e;
  color: #8189ab;
  font: 13px system-ui, sans-serif;
}
</style>
