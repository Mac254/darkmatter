<script setup lang="ts">
import { LvIcon } from '@lovince/icons/vue'
import type { IconName } from '@lovince/icons'
import { claude, run, shell } from './state'

interface Item {
  readonly label: string
  readonly icon: IconName
  readonly action: () => void
  readonly active?: () => boolean
}

const top: readonly Item[] = [
  { label: 'Files', icon: 'folder', action: () => (shell.sidebar = !shell.sidebar), active: () => shell.sidebar },
  { label: 'Find in workspace', icon: 'search', action: () => void run('Search', 'Find in Workspace') },
  { label: 'Claude', icon: 'spark', action: () => void claude('toggle'), active: () => shell.state?.claude.open === true },
  { label: 'Changes', icon: 'share', action: () => void run('Git', 'Changes') },
  { label: 'Problems', icon: 'warning', action: () => void run('View', 'Problems') },
  { label: 'Extensions', icon: 'install', action: () => void run('View', 'Extensions') },
]

const bottom: readonly Item[] = [
  { label: 'Themes', icon: 'palette', action: () => void run('View', 'Themes') },
  { label: 'Settings', icon: 'settings', action: () => void run('File', 'Settings') },
]
</script>

<template>
  <nav class="rail" aria-label="Views">
    <button
      v-for="item in top"
      :key="item.label"
      type="button"
      class="rail-button"
      :class="{ active: item.active?.() }"
      :title="item.label"
      :aria-label="item.label"
      :aria-pressed="item.active ? item.active() : undefined"
      @click="item.action"
    >
      <LvIcon :name="item.icon" :size="20" />
    </button>
    <span class="spacer" />
    <button
      v-for="item in bottom"
      :key="item.label"
      type="button"
      class="rail-button"
      :title="item.label"
      :aria-label="item.label"
      @click="item.action"
    >
      <LvIcon :name="item.icon" :size="20" />
    </button>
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
