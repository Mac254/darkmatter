<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import Tip from './Tip.vue'
import { LvIcon } from '@lovince/icons/vue'
import { startDrag } from './dock'
import { fileGlyph } from './glyphs'
import { act, focusEditor, shell, type Tab } from './state'

const open = (tab: Tab) => {
  void act('switch', { id: tab.id })
  focusEditor()
}

const close = (tab: Tab) => void act('close', { id: tab.id })

const shortPath = (tab: Tab) => {
  const root = shell.state?.root ?? ''
  if (root && tab.path.startsWith(`${root}/`)) return tab.path.slice(root.length + 1)
  return tab.path.replace(/^\/home\/[^/]+/, '~') || tab.label
}

const onAux = (event: MouseEvent, tab: Tab) => {
  if (event.button === 1) close(tab)
}

const current = 'bg-background text-foreground before:absolute before:inset-x-0 before:top-0 before:h-0.5 before:bg-primary after:absolute after:inset-x-0 after:-bottom-px after:h-px after:bg-background'
</script>

<template>
  <div class="flex h-9 overflow-x-auto overflow-y-hidden border-b border-border bg-card [scrollbar-width:none]" role="tablist" data-tour="tabs" aria-label="Open files">
    <div
      v-for="tab in shell.state?.tabs ?? []"
      :key="tab.id"
      class="group relative flex max-w-[220px] flex-none cursor-pointer items-center gap-1.5 border-r border-border pr-1.5 pl-3 text-[13px]"
      :class="tab.current ? current : 'text-muted-foreground hover:text-foreground'"
      role="tab"
      :aria-selected="tab.current"
      tabindex="0"
      @click="open(tab)"
      @auxclick="onAux($event, tab)"
      @pointerdown="startDrag({ kind: 'tab', id: tab.id, label: tab.label }, $event)"
      @keydown.enter="open(tab)"
    >
      <span class="font-icons" :style="{ color: fileGlyph({ name: tab.label, path: tab.path, folder: false }).color }" aria-hidden="true">
        {{ fileGlyph({ name: tab.label, path: tab.path, folder: false }).icon }}
      </span>
      <Tip :label="shortPath(tab)">
        <span class="truncate" :class="{ 'text-destructive-ink': tab.errors > 0 }">{{ tab.label }}</span>
      </Tip>
      <Tip :label="tab.modified ? 'Unsaved changes. Close.' : 'Close'">
        <LvButton class="group/close relative grid size-5 cursor-pointer place-items-center rounded-sm hover:bg-hover" :class="tab.modified || tab.current ? 'opacity-100' : 'opacity-0 group-hover:opacity-100 focus-visible:opacity-100'" :aria-label="`Close ${tab.label}`" @click.stop="close(tab)">
          <span class="size-2 rounded-full bg-current" :class="tab.modified ? 'block group-hover/close:hidden' : 'hidden'" aria-hidden="true" />
          <LvIcon name="close" :size="12" :class="{ 'hidden group-hover/close:block': tab.modified }" />
        </LvButton>
      </Tip>
    </div>
  </div>
</template>
