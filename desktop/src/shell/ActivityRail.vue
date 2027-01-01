<script setup lang="ts">
import { menuItem, menuPanel, quietButton } from './ui'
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
  { label: 'Documentation', action: () => void act('open_guide', { name: 'guide' }) },
] as const

const bottom: readonly Item[] = [
  { label: 'Themes', icon: 'palette', action: () => void run('View', 'Themes') },
  { label: 'Settings', icon: 'settings', action: () => void run('File', 'Settings') },
]

const railButton = `relative grid size-9 place-items-center rounded-md ${quietButton}`
</script>

<template>
  <nav class="flex w-12 flex-col items-center gap-1 border-r border-border bg-card py-2" aria-label="Views">
    <Tip v-for="item in top" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <LvButton
        :class="[railButton, item.active?.() ? 'text-foreground before:absolute before:top-2 before:bottom-2 before:-left-1.5 before:w-0.5 before:rounded-full before:bg-primary' : '']"
        :aria-label="item.label"
        :data-tour="item.tour"
        :aria-pressed="item.active ? item.active() : undefined"
        @click="item.action"
      >
        <AppIcon :name="item.icon" :size="20" />
        <span v-if="item.badge && item.badge() > 0" class="absolute right-px bottom-0.5 box-border h-[15px] min-w-[15px] rounded-full bg-primary px-[3px] text-center text-[10px]/[15px] font-bold text-primary-foreground" aria-hidden="true">{{ item.badge() > 99 ? '99+' : item.badge() }}</span>
      </LvButton>
    </Tip>
    <span class="flex-1" />
    <LvDropdownMenuRoot v-model:open="helpOpen">
      <Tip label="Help" side="right">
        <LvDropdownMenuTrigger :class="railButton" data-tour="help" aria-label="Help">
          <AppIcon name="help" :size="20" />
        </LvDropdownMenuTrigger>
      </Tip>
      <LvDropdownMenuPortal>
        <LvDropdownMenuContent :class="[menuPanel, 'min-w-[180px]']" data-ui-keys>
          <LvDropdownMenuItem v-for="entry in help" :key="entry.label" :class="menuItem" @select="entry.action">{{ entry.label }}</LvDropdownMenuItem>
        </LvDropdownMenuContent>
      </LvDropdownMenuPortal>
    </LvDropdownMenuRoot>
    <Tip v-for="item in bottom" :key="item.label" :label="item.label" :keys="item.keys" side="right">
      <LvButton :class="railButton" :aria-label="item.label" @click="item.action">
        <AppIcon :name="item.icon" :size="20" />
      </LvButton>
    </Tip>
  </nav>
</template>
