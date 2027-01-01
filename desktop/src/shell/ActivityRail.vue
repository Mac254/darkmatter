<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import AppIcon from './AppIcon.vue'
import { LvDropdownMenuContent, LvDropdownMenuItem, LvDropdownMenuPortal, LvDropdownMenuRoot, LvDropdownMenuTrigger } from '@lovince/ui-vue/dropdown-menu'
import Tip from './Tip.vue'
import type { IconName } from '@lovince/icons'
import type { OwnIcon } from './AppIcon.vue'
import { onMounted, onUnmounted, ref, watch } from 'vue'
import { git, refreshGit } from './git'
import type { View } from './state'
import { act, claude, run, shell } from './state'
import { startTour } from './tour'

interface Item {
  readonly label: string
  readonly keys?: string
  readonly icon: IconName | OwnIcon
  readonly action: () => void
  readonly active?: () => boolean
  readonly badge?: () => number
  readonly tour?: string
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
  { label: 'Files', keys: 'Ctrl B', icon: 'folder', tour: 'files', action: () => show('files'), active: () => shell.sidebar && shell.view === 'files' },
  { label: 'Find in workspace', keys: 'Ctrl Shift F', icon: 'search', action: () => void run('Search', 'Find in Workspace') },
  { label: 'Claude', keys: 'Alt C', icon: 'spark', action: () => void claude('toggle'), active: () => shell.state?.claude.open === true },
  {
    label: 'Source control',
    keys: 'Ctrl Shift G',
    icon: 'branch',
    tour: 'git',
    action: () => show('git'),
    active: () => shell.sidebar && shell.view === 'git',
    badge: () => git.status?.changes.length ?? 0,
  },
  { label: 'Problems', icon: 'warning', action: () => void run('View', 'Problems') },
  { label: 'Code Map', keys: 'Alt M', icon: 'map', tour: 'map', action: () => void run('View', 'Code Map') },
  { label: 'Extensions', keys: 'Ctrl Shift X', icon: 'extensions', tour: 'extensions', action: () => show('extensions'), active: () => shell.sidebar && shell.view === 'extensions' },
]

const helpOpen = ref(false)

const help = [
  { label: 'Take the tour', action: startTour },
  { label: 'Window guide', action: () => void act('open_guide', { name: 'window' }) },
  { label: 'Keyboard shortcuts', action: () => void act('open_guide', { name: 'shortcuts' }) },
  { label: 'All guides', action: () => void act('open_guide', { name: 'guide' }) },
] as const

const bottom: readonly Item[] = [
  { label: 'Themes', icon: 'palette', action: () => void run('View', 'Themes') },
  { label: 'Settings', icon: 'settings', action: () => void run('File', 'Settings') },
]
</script>

<template>
  <nav class="rail" aria-label="Views">
    <Tip v-for="item in top" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <LvButton
        class="rail-button"
        :class="{ active: item.active?.() }"
        :aria-label="item.label"
        :data-tour="item.tour"
        :aria-pressed="item.active ? item.active() : undefined"
        @click="item.action"
      >
        <AppIcon :name="item.icon" :size="20" />
        <span v-if="item.badge && item.badge() > 0" class="badge" aria-hidden="true">{{ item.badge() > 99 ? '99+' : item.badge() }}</span>
      </LvButton>
    </Tip>
    <span class="spacer" />
    <LvDropdownMenuRoot v-model:open="helpOpen">
      <Tip label="Help" side="right">
        <LvDropdownMenuTrigger class="rail-button" data-tour="help" aria-label="Help">
          <AppIcon name="help" :size="20" />
        </LvDropdownMenuTrigger>
      </Tip>
      <LvDropdownMenuPortal>
        <LvDropdownMenuContent class="help-menu" data-ui-keys>
          <LvDropdownMenuItem v-for="entry in help" :key="entry.label" class="help-item" @select="entry.action">{{ entry.label }}</LvDropdownMenuItem>
        </LvDropdownMenuContent>
      </LvDropdownMenuPortal>
    </LvDropdownMenuRoot>
    <Tip v-for="item in bottom" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <LvButton class="rail-button" :aria-label="item.label" @click="item.action">
        <AppIcon :name="item.icon" :size="20" />
      </LvButton>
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
.help-menu {
  z-index: 40;
  display: flex;
  flex-direction: column;
  min-width: 180px;
  padding: 4px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 8px;
  background: var(--lovince-color-surface-raised);
  box-shadow: 0 8px 24px rgb(0 0 0 / 0.35);
}

.help-item {
  padding: 7px 10px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg);
  font: inherit;
  font-size: 13px;
  text-align: left;
  cursor: pointer;
}

.help-item:hover,
.help-item[data-highlighted] {
  background: var(--lovince-color-hover);
  outline: none;
}
</style>
