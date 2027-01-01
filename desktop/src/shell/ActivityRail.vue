<script setup lang="ts">
import AppIcon from './AppIcon.vue'
import Tip from './Tip.vue'
import type { IconName } from '@lovince/icons'
import type { OwnIcon } from './AppIcon.vue'
import { onMounted, onUnmounted, watch } from 'vue'
import { git, refreshGit } from './git'
import type { View } from './state'
import { claude, run, shell } from './state'

interface Item {
  readonly label: string
  readonly keys?: string
  readonly icon: IconName | OwnIcon
  readonly action: () => void
  readonly active?: () => boolean
  readonly badge?: () => number
}

let timer: ReturnType<typeof setTimeout> | undefined

watch(
  () => shell.state,
  () => {
    clearTimeout(timer)
    timer = setTimeout(() => void refreshGit(), 400)
  },
)

let poll: ReturnType<typeof setInterval> | undefined

onMounted(() => {
  window.addEventListener('focus', refreshGit)
  poll = setInterval(() => {
    if (document.visibilityState === 'visible') void refreshGit()
  }, 4000)
})
onUnmounted(() => {
  window.removeEventListener('focus', refreshGit)
  clearInterval(poll)
})

const show = (view: View) => {
  if (shell.sidebar && shell.view === view) {
    shell.sidebar = false
    return
  }
  shell.view = view
  shell.sidebar = true
}

const top: readonly Item[] = [
  { label: 'Files', keys: 'Ctrl B', icon: 'folder', action: () => show('files'), active: () => shell.sidebar && shell.view === 'files' },
  { label: 'Find in workspace', keys: 'Ctrl Shift F', icon: 'search', action: () => void run('Search', 'Find in Workspace') },
  { label: 'Claude', keys: 'Alt C', icon: 'spark', action: () => void claude('toggle'), active: () => shell.state?.claude.open === true },
  {
    label: 'Source control',
    keys: 'Ctrl Shift G',
    icon: 'branch',
    action: () => show('git'),
    active: () => shell.sidebar && shell.view === 'git',
    badge: () => git.status?.changes.length ?? 0,
  },
  { label: 'Problems', icon: 'warning', action: () => void run('View', 'Problems') },
  { label: 'Extensions', keys: 'Ctrl Shift X', icon: 'extensions', action: () => show('extensions'), active: () => shell.sidebar && shell.view === 'extensions' },
]

const bottom: readonly Item[] = [
  { label: 'Themes', icon: 'palette', action: () => void run('View', 'Themes') },
  { label: 'Settings', icon: 'settings', action: () => void run('File', 'Settings') },
]
</script>

<template>
  <nav class="rail" aria-label="Views">
    <Tip v-for="item in top" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <button
        type="button"
        class="rail-button"
        :class="{ active: item.active?.() }"
        :aria-label="item.label"
        :aria-pressed="item.active ? item.active() : undefined"
        @click="item.action"
      >
        <AppIcon :name="item.icon" :size="20" />
        <span v-if="item.badge && item.badge() > 0" class="badge" aria-hidden="true">{{ item.badge() > 99 ? '99+' : item.badge() }}</span>
      </button>
    </Tip>
    <span class="spacer" />
    <Tip v-for="item in bottom" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <button type="button" class="rail-button" :aria-label="item.label" @click="item.action">
        <AppIcon :name="item.icon" :size="20" />
      </button>
    </Tip>
  </nav>
</template>

<style scoped>
.rail {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
  width: 48px;
  padding: 8px 0;
  background: var(--lovince-color-surface-raised);
  border-right: 1px solid var(--lovince-color-line);
}

.spacer {
  flex: 1;
}

.rail-button {
  position: relative;
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  cursor: pointer;
  transition: color 120ms ease, background 120ms ease;
}

.rail-button:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.rail-button.active {
  color: var(--lovince-color-fg);
}

.badge {
  position: absolute;
  right: 1px;
  bottom: 2px;
  min-width: 15px;
  height: 15px;
  padding: 0 3px;
  border-radius: 999px;
  background: var(--lovince-color-accent);
  color: var(--lovince-color-fg-on-accent);
  font-size: 10px;
  font-weight: 700;
  line-height: 15px;
  text-align: center;
  box-sizing: border-box;
}

.rail-button.active::before {
  content: '';
  position: absolute;
  left: -6px;
  top: 8px;
  bottom: 8px;
  width: 2px;
  border-radius: 2px;
  background: var(--lovince-color-accent);
}
</style>
