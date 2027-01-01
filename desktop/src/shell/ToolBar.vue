<script setup lang="ts">
import { menuItem, menuKeys, menuPanel, quietButton } from './ui'
import { LvIcon } from '@lovince/icons/vue'
import type { IconName } from '@lovince/icons'
import { LvDropdownMenuItem, LvDropdownMenuPortal } from '@lovince/ui-vue/dropdown-menu'
import { LvMenubarContent, LvMenubarMenu, LvMenubarRoot, LvMenubarTrigger } from '@lovince/ui-vue/menubar'
import { LvToolbarButton, LvToolbarRoot, LvToolbarSeparator } from '@lovince/ui-vue/toolbar'
import { computed } from 'vue'
import AppIcon from './AppIcon.vue'
import type { OwnIcon } from './AppIcon.vue'
import Tip from './Tip.vue'
import { claude, focusEditor, run, shell, type Command } from './state'

interface Button {
  readonly label: string
  readonly keys?: string
  readonly icon: IconName | OwnIcon
  readonly own?: boolean
  readonly action: () => void
}

const menus = computed(() => {
  const found = new Map<string, Command[]>()
  for (const command of shell.commands) found.set(command.menu, [...(found.get(command.menu) ?? []), command])
  return [...found.entries()]
})

const choose = (command: Command) => {
  void run(command.menu, command.name)
  focusEditor()
}

const groups: readonly (readonly Button[])[] = [
  [
    { label: 'Save', keys: 'Ctrl S', icon: 'save', own: true, action: () => void run('File', 'Save') },
    { label: 'Save all', icon: 'saveAll', own: true, action: () => void run('File', 'Save All') },
  ],
  [
    { label: 'Find and replace', icon: 'search', action: () => void run('Search', 'Find and Replace') },
    { label: 'Outline', icon: 'outline', own: true, action: () => void run('View', 'Outline') },
    { label: 'Code Map', keys: 'Alt M', icon: 'map', own: true, action: () => void run('View', 'Code Map') },
  ],
  [
    { label: 'Run a task', icon: 'play', own: true, action: () => void run('Run', 'Run Task') },
    { label: 'Start debugging', keys: 'F5', icon: 'bug', own: true, action: () => void run('Run', 'Start Debugging') },
    { label: 'Toggle breakpoint', keys: 'F9', icon: 'breakpoint', own: true, action: () => void run('Run', 'Toggle Breakpoint') },
  ],
  [
    { label: 'Terminal', keys: 'Ctrl `', icon: 'terminal', own: true, action: () => void run('Terminal', 'Toggle Terminal') },
    { label: 'Claude', keys: 'Alt C', icon: 'spark', action: () => void claude('toggle') },
  ],
]
</script>

<template>
  <div class="flex h-8 items-center gap-0.5 border-b border-border bg-card pr-2 pl-1 text-[13px]" data-glass="bar">
    <LvMenubarRoot class="flex items-center" aria-label="Menus" data-ui-keys>
      <LvMenubarMenu v-for="[menu, items] in menus" :key="menu" :value="menu">
        <LvMenubarTrigger :class="[quietButton, 'h-6 rounded-md px-[9px] data-[state=open]:bg-hover data-[state=open]:text-foreground']">{{ menu }}</LvMenubarTrigger>
        <LvDropdownMenuPortal>
          <LvMenubarContent :class="[menuPanel, 'max-h-[70vh] min-w-[240px] overflow-auto']" data-ui-keys>
            <LvDropdownMenuItem v-for="item in items" :key="item.name" :class="menuItem" :title="item.about" @select="choose(item)">
              <span class="flex-1 whitespace-nowrap">{{ item.name }}</span>
              <span v-if="item.shortcut" :class="menuKeys">{{ item.shortcut }}</span>
            </LvDropdownMenuItem>
          </LvMenubarContent>
        </LvDropdownMenuPortal>
      </LvMenubarMenu>
    </LvMenubarRoot>
    <span class="flex-1" />
    <LvToolbarRoot class="flex items-center gap-0.5" aria-label="Actions" data-ui-keys>
      <template v-for="(group, index) in groups" :key="index">
        <LvToolbarSeparator v-if="index > 0" class="mx-1.5 h-4 w-px bg-border" />
        <Tip v-for="button in group" :key="button.label" :label="button.label" :keys="button.keys">
          <LvToolbarButton :class="[quietButton, 'grid h-[26px] w-7 place-items-center rounded-md']" :aria-label="button.label" @click="button.action">
            <AppIcon v-if="button.own" :name="button.icon" :size="15" />
            <LvIcon v-else :name="button.icon as IconName" :size="15" />
          </LvToolbarButton>
        </Tip>
      </template>
    </LvToolbarRoot>
  </div>
</template>
