<script setup lang="ts">
import {
  LvCommandEmpty,
  LvCommandGroup,
  LvCommandInput,
  LvCommandItem,
  LvCommandList,
  LvCommandRoot,
} from '@lovince/ui-vue/command'
import { LvDialogContent, LvDialogOverlay, LvDialogPortal, LvDialogRoot, LvDialogTitle } from '@lovince/ui-vue/dialog'
import { computed } from 'vue'
import { focusEditor, run, shell, type Command } from './state'

const groups = computed(() => {
  const byMenu = new Map<string, Command[]>()
  for (const command of shell.commands) {
    const list = byMenu.get(command.menu) ?? []
    list.push(command)
    byMenu.set(command.menu, list)
  }
  return [...byMenu.entries()]
})

const choose = (command: Command) => {
  shell.palette = false
  focusEditor()
  void run(command.menu, command.name)
}
</script>

<template>
  <LvDialogRoot v-model:open="shell.palette">
    <LvDialogPortal>
      <LvDialogOverlay class="palette-overlay" />
      <LvDialogContent class="palette" data-ui-keys>
        <LvDialogTitle class="sr-only">Commands</LvDialogTitle>
        <LvCommandRoot>
          <LvCommandInput class="palette-input" placeholder="Type a command, such as save or commit" />
          <LvCommandList class="palette-list">
            <LvCommandEmpty class="palette-empty">No matching command</LvCommandEmpty>
            <LvCommandGroup v-for="[menu, commands] in groups" :key="menu" :heading="menu" class="palette-group">
              <LvCommandItem
                v-for="command in commands"
                :key="`${menu}/${command.name}`"
                :value="`${menu} ${command.name}`"
                :keywords="[command.about]"
                class="palette-item"
                @select="choose(command)"
              >
                <span class="palette-name">{{ command.name }}</span>
                <span class="palette-about">{{ command.about }}</span>
                <kbd v-if="command.shortcut" class="palette-key">{{ command.shortcut }}</kbd>
              </LvCommandItem>
            </LvCommandGroup>
          </LvCommandList>
        </LvCommandRoot>
      </LvDialogContent>
    </LvDialogPortal>
  </LvDialogRoot>
</template>

<style>
.palette-overlay {
  position: fixed;
  inset: 0;
  z-index: 40;
  background: color-mix(in oklch, var(--lovince-color-scrim) 30%, transparent);
}

.palette {
  position: fixed;
  left: 50%;
  top: 72px;
  z-index: 41;
  width: min(620px, calc(100vw - 48px));
  translate: -50% 0;
  overflow: hidden;
  border: 1px solid var(--lovince-color-line);
  border-radius: 12px;
  background: var(--lovince-color-surface-raised);
  box-shadow: var(--lovince-shadow-xl);
  color: var(--lovince-color-fg);
}

.palette-input {
  width: 100%;
  height: 46px;
  padding: 0 16px;
  border: 0;
  border-bottom: 1px solid var(--lovince-color-line);
  background: transparent;
  color: inherit;
  font: inherit;
  font-size: 15px;
  outline: none;
  box-sizing: border-box;
}

.palette-list {
  max-height: min(420px, 60vh);
  overflow: auto;
  padding: 6px;
}

.palette-empty {
  padding: 16px;
  color: var(--lovince-color-fg-muted);
  font-size: 13px;
}

.palette-group [data-command-heading] {
  padding: 8px 10px 4px;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.palette-item {
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: baseline;
  gap: 12px;
  padding: 7px 10px;
  border-radius: 6px;
  font-size: 13px;
  cursor: pointer;
}

.palette-item[data-highlighted],
.palette-item[aria-selected='true'] {
  background: var(--lovince-color-accent-subtle);
}

.palette-about {
  overflow: hidden;
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.palette-key {
  color: var(--lovince-color-fg-subtle);
  font: 11px var(--lovince-font-sans);
}

.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  overflow: hidden;
  clip: rect(0 0 0 0);
  white-space: nowrap;
}
</style>
