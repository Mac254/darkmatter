<script setup lang="ts">
import { menuKeys } from './ui'
import { LvButton } from '@lovince/ui-vue/button'
import AppIcon from './AppIcon.vue'
import Tip from './Tip.vue'
import { LvIcon } from '@lovince/icons/vue'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { onMounted, onUnmounted, ref } from 'vue'
import { claude, run, shell } from './state'

const appWindow = getCurrentWindow()
const maximized = ref(false)
let stop: (() => void) | undefined

const refresh = async () => {
  maximized.value = await appWindow.isMaximized()
}

onMounted(async () => {
  await refresh()
  stop = await appWindow.onResized(() => void refresh())
})

onUnmounted(() => stop?.())

const action = 'inline-flex h-7 cursor-pointer items-center gap-1.5 rounded-md px-2.5 hover:bg-hover'
const control = 'grid h-10 w-11 cursor-pointer place-items-center hover:bg-hover'
</script>

<template>
  <header class="grid h-10 grid-cols-[1fr_minmax(240px,520px)_1fr] items-center gap-3 border-b border-border bg-card pl-3 text-[13px]" data-glass="bar" data-tauri-drag-region>
    <div class="flex min-w-0 items-center gap-2" data-tauri-drag-region>
      <span class="grid size-[22px] place-items-center rounded-md bg-primary text-xs font-bold text-primary-foreground" aria-hidden="true">D</span>
      <span class="truncate font-semibold" data-tauri-drag-region>{{ shell.state?.project ?? 'Darkmatter' }}</span>
      <span v-if="shell.state?.branch" class="inline-flex items-center gap-1 whitespace-nowrap rounded-full bg-muted px-2 py-0.5 text-xs text-muted-foreground" data-tauri-drag-region>
        <span class="font-icons" aria-hidden="true">&#xe725;</span>{{ shell.state.branch }}
      </span>
    </div>

    <Tip label="Search files and commands" keys="Ctrl Shift P">
    <LvButton class="flex h-7 cursor-pointer items-center gap-2 rounded-md border border-border bg-background px-2.5 text-muted-foreground transition-colors hover:border-border-strong motion-reduce:transition-none" data-tour="search" @click="shell.palette = true">
      <LvIcon name="search" :size="14" />
      <span class="flex-1 text-left">Search files and commands</span>
      <kbd :class="menuKeys">Ctrl Shift P</kbd>
    </LvButton>
    </Tip>

    <div class="flex min-w-0 items-center justify-end gap-2">
      <Tip :label="shell.state?.claude.open ? 'Close Claude' : 'Open Claude'" keys="Alt C">
        <LvButton
          data-tour="claude"
          :class="[action, { 'bg-primary-subtle text-primary-ink hover:bg-primary-subtle': shell.state?.claude.open }]"
          :aria-pressed="shell.state?.claude.open ?? false"
          @click="claude('toggle')"
        >
          <LvIcon name="spark" :size="15" />
          <span>Claude</span>
        </LvButton>
      </Tip>
      <Tip label="Run the app beside the code">
        <LvButton :class="action" data-tour="preview" @click="run('View', 'App Preview')">
          <AppIcon name="play" :size="14" />
          <span>Preview</span>
        </LvButton>
      </Tip>
      <Tip label="Run a task">
        <LvButton :class="[action, 'w-7 justify-center px-0']" aria-label="Run a task" @click="run('Run', 'Run Task')">
          <AppIcon name="terminal" :size="15" />
        </LvButton>
      </Tip>
      <div class="ml-1 flex">
        <Tip label="Minimise">
          <LvButton :class="control" aria-label="Minimise" @click="appWindow.minimize()">
            <LvIcon name="minus" :size="14" />
          </LvButton>
        </Tip>
        <Tip :label="maximized ? 'Restore' : 'Maximise'">
          <LvButton :class="control" :aria-label="maximized ? 'Restore' : 'Maximise'" @click="appWindow.toggleMaximize()">
            <span class="rounded-[2px] border-[1.5px] border-current" :class="maximized ? 'size-[9px] shadow-[2px_-2px_0_-0.5px_var(--color-card),3px_-3px_0_0_currentColor]' : 'size-2.5'" aria-hidden="true" />
          </LvButton>
        </Tip>
        <Tip label="Close">
          <LvButton :class="[control, 'hover:bg-destructive hover:text-destructive-foreground']" aria-label="Close" @click="appWindow.close()">
            <LvIcon name="close" :size="14" />
          </LvButton>
        </Tip>
      </div>
    </div>
  </header>
</template>
