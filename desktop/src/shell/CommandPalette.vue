<script setup lang="ts">
import { menuKeys } from './ui'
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
      <LvDialogOverlay class="glass-scrim fixed inset-0 z-40 bg-scrim/30" />
      <LvDialogContent class="glass-float fixed top-[72px] left-1/2 z-41 w-[min(620px,calc(100vw-48px))] -translate-x-1/2 overflow-hidden rounded-lg border border-border bg-card text-foreground shadow-xl" data-ui-keys>
        <LvDialogTitle class="sr-only">Commands</LvDialogTitle>
        <LvCommandRoot>
          <LvCommandInput class="box-border h-[46px] w-full border-b border-border bg-transparent px-4 text-[15px] outline-none" placeholder="Type a command, such as save or commit" />
          <LvCommandList class="max-h-[min(420px,60vh)] overflow-auto p-1.5">
            <LvCommandEmpty class="p-4 text-[13px] text-muted-foreground">No matching command</LvCommandEmpty>
            <LvCommandGroup v-for="[menu, commands] in groups" :key="menu" :heading="menu" class="[&_[data-command-heading]]:px-2.5 [&_[data-command-heading]]:pt-2 [&_[data-command-heading]]:pb-1 [&_[data-command-heading]]:text-[11px] [&_[data-command-heading]]:font-semibold [&_[data-command-heading]]:uppercase [&_[data-command-heading]]:tracking-[0.06em] [&_[data-command-heading]]:text-muted-foreground">
              <LvCommandItem
                v-for="command in commands"
                :key="`${menu}/${command.name}`"
                :value="`${menu} ${command.name}`"
                :keywords="[command.about]"
                class="grid cursor-pointer grid-cols-[auto_1fr_auto] items-baseline gap-3 rounded-md px-2.5 py-[7px] text-[13px] data-highlighted:bg-primary-subtle aria-selected:bg-primary-subtle"
                @select="choose(command)"
              >
                <span>{{ command.name }}</span>
                <span class="truncate text-xs text-muted-foreground">{{ command.about }}</span>
                <kbd v-if="command.shortcut" :class="menuKeys">{{ command.shortcut }}</kbd>
              </LvCommandItem>
            </LvCommandGroup>
          </LvCommandList>
        </LvCommandRoot>
      </LvDialogContent>
    </LvDialogPortal>
  </LvDialogRoot>
</template>
