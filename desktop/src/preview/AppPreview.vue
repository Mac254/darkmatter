<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { invoke } from '@tauri-apps/api/core'
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { run } from '../shell/state'

const props = defineProps<{
  readonly url: string
  readonly root: string
  readonly title?: string
}>()

const emit = defineEmits<{ failed: [message: string]; close: [] }>()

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

const button = 'grid size-[26px] cursor-pointer place-items-center rounded-md text-[15px]/none hover:bg-hover'
</script>

<template>
  <aside class="flex min-w-0 cursor-auto flex-col border-l border-border bg-card text-foreground" aria-label="App preview">
    <header class="flex h-[34px] items-center gap-2.5 border-b border-border pr-2 pl-3.5 text-xs/none font-medium">
      <span class="size-[7px] flex-none rounded-full bg-success" aria-hidden="true" />
      <span v-if="title" class="min-w-0 flex-1 truncate">{{ title }}</span>
      <span v-else class="min-w-0 flex-1 truncate font-mono" :title="url">{{ address() }}</span>
      <span v-if="title" class="flex-none text-muted-foreground">Click a file to open it</span>
      <span v-else class="flex-none text-muted-foreground">Alt+click opens the code</span>
      <LvButton :class="button" title="Reload" :aria-label="`Reload the ${title ?? 'app'}`" @click="reload">↻</LvButton>
      <LvButton v-if="title" :class="button" :title="`Close the ${title}`" :aria-label="`Close the ${title}`" @click="emit('close')">×</LvButton>
      <LvButton v-else :class="button" title="Close the preview" aria-label="Close the preview" @click="run('View', 'App Preview')">×</LvButton>
    </header>
    <div ref="body" class="relative flex-1 bg-white">
      <p v-if="!opened" class="absolute inset-0 grid place-items-center bg-card text-[13px] text-muted-foreground">Opening {{ title ?? address() }}…</p>
    </div>
  </aside>
</template>
