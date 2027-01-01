<script setup lang="ts">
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
</script>

<template>
  <header class="titlebar" data-tauri-drag-region>
    <div class="titlebar-start" data-tauri-drag-region>
      <span class="brand" aria-hidden="true">D</span>
      <span class="project" data-tauri-drag-region>{{ shell.state?.project ?? 'Darkmatter' }}</span>
      <span v-if="shell.state?.branch" class="branch" data-tauri-drag-region>
        <span class="glyph" aria-hidden="true">&#xe725;</span>{{ shell.state.branch }}
      </span>
    </div>

    <Tip label="Search files and commands" keys="Ctrl Shift P">
    <LvButton class="search" data-tour="search" @click="shell.palette = true">
      <LvIcon name="search" :size="14" />
      <span>Search files and commands</span>
      <kbd>Ctrl Shift P</kbd>
    </LvButton>
    </Tip>

    <div class="titlebar-end">
      <Tip :label="shell.state?.claude.open ? 'Close Claude' : 'Open Claude'" keys="Alt C">
        <LvButton
          class="action claude"
          data-tour="claude"
          :class="{ on: shell.state?.claude.open }"
          :aria-pressed="shell.state?.claude.open ?? false"
          @click="claude('toggle')"
        >
          <LvIcon name="spark" :size="15" />
          <span>Claude</span>
        </LvButton>
      </Tip>
      <Tip label="Run the app beside the code">
        <LvButton class="action" data-tour="preview" @click="run('View', 'App Preview')">
          <AppIcon name="play" :size="14" />
          <span>Preview</span>
        </LvButton>
      </Tip>
      <Tip label="Run a task">
        <LvButton class="action icon-only" aria-label="Run a task" @click="run('Run', 'Run Task')">
          <AppIcon name="terminal" :size="15" />
        </LvButton>
      </Tip>
      <div class="controls">
        <Tip label="Minimise">
          <LvButton class="control" aria-label="Minimise" @click="appWindow.minimize()">
            <LvIcon name="minus" :size="14" />
          </LvButton>
        </Tip>
        <Tip :label="maximized ? 'Restore' : 'Maximise'">
          <LvButton class="control" :aria-label="maximized ? 'Restore' : 'Maximise'" @click="appWindow.toggleMaximize()">
            <span class="square" :class="{ restore: maximized }" aria-hidden="true" />
          </LvButton>
        </Tip>
        <Tip label="Close">
          <LvButton class="control close" aria-label="Close" @click="appWindow.close()">
            <LvIcon name="close" :size="14" />
          </LvButton>
        </Tip>
      </div>
    </div>
  </header>
</template>

<style scoped>
.titlebar {
  display: grid;
  grid-template-columns: 1fr minmax(240px, 520px) 1fr;
  align-items: center;
  gap: 12px;
  height: 40px;
  padding-left: 12px;
  background: var(--lovince-color-surface-raised);
  border-bottom: 1px solid var(--lovince-color-line);
  font-size: 13px;
}

.titlebar-start,
.titlebar-end {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}

.titlebar-end {
  justify-content: flex-end;
}

.brand {
  display: grid;
  place-items: center;
  width: 22px;
  height: 22px;
  border-radius: 6px;
  background: var(--lovince-color-accent);
  color: var(--lovince-color-fg-on-accent);
  font-weight: 700;
  font-size: 12px;
}

.project {
  overflow: hidden;
  font-weight: 600;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.branch {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  padding: 2px 8px;
  border-radius: 999px;
  background: var(--lovince-color-surface-sunken);
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  white-space: nowrap;
}

.glyph {
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
}

.search {
  display: flex;
  align-items: center;
  gap: 8px;
  height: 28px;
  padding: 0 10px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 8px;
  background: var(--lovince-color-surface);
  color: var(--lovince-color-fg-muted);
  font: inherit;
  cursor: pointer;
  transition: border-color 120ms ease;
}

.search:hover {
  border-color: var(--lovince-color-line-strong);
}

.search span {
  flex: 1;
  text-align: left;
}

kbd {
  font: 11px var(--lovince-font-sans);
  color: var(--lovince-color-fg-subtle);
}

.action {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 28px;
  padding: 0 10px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: inherit;
  font: inherit;
  cursor: pointer;
}

.action.claude.on {
  background: var(--lovince-color-accent-subtle);
  color: var(--lovince-color-accent-ink);
}

.action.icon-only {
  width: 28px;
  padding: 0;
  justify-content: center;
}

.action:hover,
.control:hover {
  background: var(--lovince-color-hover);
}

.controls {
  display: flex;
  margin-left: 4px;
}

.control {
  display: grid;
  place-items: center;
  width: 44px;
  height: 40px;
  border: 0;
  background: transparent;
  color: inherit;
  cursor: pointer;
}

.control.close:hover {
  background: var(--lovince-color-danger);
  color: #fff;
}

.square {
  width: 10px;
  height: 10px;
  border: 1.5px solid currentColor;
  border-radius: 2px;
}

.square.restore {
  width: 9px;
  height: 9px;
  box-shadow: 2px -2px 0 -0.5px var(--lovince-color-surface-raised), 3px -3px 0 0 currentColor;
}
</style>
