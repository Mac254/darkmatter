<script setup lang="ts">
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
  <div class="toolbar">
    <LvMenubarRoot class="tb-menus" aria-label="Menus" data-ui-keys>
      <LvMenubarMenu v-for="[menu, items] in menus" :key="menu" :value="menu">
        <LvMenubarTrigger class="tb-menu-button">{{ menu }}</LvMenubarTrigger>
        <LvDropdownMenuPortal>
          <LvMenubarContent class="tb-menu-list" data-ui-keys>
            <LvDropdownMenuItem v-for="item in items" :key="item.name" class="tb-menu-item" :title="item.about" @select="choose(item)">
              <span class="tb-item-name">{{ item.name }}</span>
              <span v-if="item.shortcut" class="tb-item-keys">{{ item.shortcut }}</span>
            </LvDropdownMenuItem>
          </LvMenubarContent>
        </LvDropdownMenuPortal>
      </LvMenubarMenu>
    </LvMenubarRoot>
    <span class="tb-spacer" />
    <LvToolbarRoot class="tb-tools" aria-label="Actions" data-ui-keys>
      <template v-for="(group, index) in groups" :key="index">
        <LvToolbarSeparator v-if="index > 0" class="tb-divider" />
        <Tip v-for="button in group" :key="button.label" :label="button.label" :keys="button.keys">
          <LvToolbarButton class="tb-tool" :aria-label="button.label" @click="button.action">
            <AppIcon v-if="button.own" :name="button.icon" :size="15" />
            <LvIcon v-else :name="button.icon as IconName" :size="15" />
          </LvToolbarButton>
        </Tip>
      </template>
    </LvToolbarRoot>
  </div>
</template>

<style>
.toolbar {
  display: flex;
  align-items: center;
  gap: 2px;
  height: 32px;
  padding: 0 8px 0 4px;
  border-bottom: 1px solid var(--lovince-color-line);
  background: var(--lovince-color-surface-raised);
  font-size: 13px;
}

.tb-menus {
  display: flex;
  align-items: center;
}

.tb-menu-button {
  height: 24px;
  padding: 0 9px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  font: inherit;
  cursor: pointer;
}

.tb-menu-button:hover,
.tb-menu-button[data-state='open'] {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.tb-menu-list {
  z-index: 50;
  display: flex;
  flex-direction: column;
  min-width: 240px;
  max-height: 70vh;
  padding: 4px;
  overflow: auto;
  border: 1px solid var(--lovince-color-line);
  border-radius: 8px;
  background: var(--lovince-color-surface-raised);
  box-shadow: 0 10px 28px rgb(0 0 0 / 0.35);
}

.tb-menu-item {
  display: flex;
  align-items: center;
  gap: 24px;
  padding: 6px 10px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg);
  font: inherit;
  text-align: left;
  cursor: pointer;
}

.tb-menu-item:hover,
.tb-menu-item[data-highlighted] {
  background: var(--lovince-color-hover);
  outline: none;
}

.tb-item-name {
  flex: 1;
  white-space: nowrap;
}

.tb-item-keys {
  color: var(--lovince-color-fg-subtle);
  font-size: 12px;
  white-space: nowrap;
}

.tb-tools {
  display: flex;
  align-items: center;
  gap: 2px;
}

.tb-spacer {
  flex: 1;
}

.tb-divider {
  width: 1px;
  height: 16px;
  margin: 0 6px;
  background: var(--lovince-color-line);
}

.tb-tool {
  display: grid;
  place-items: center;
  width: 28px;
  height: 26px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  cursor: pointer;
}

.tb-tool:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}
</style>
