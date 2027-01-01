<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import {
  LvContextMenuContent,
  LvContextMenuItem,
  LvContextMenuPortal,
  LvContextMenuRoot,
  LvContextMenuSeparator,
  LvContextMenuTrigger,
} from '@lovince/ui-vue/context-menu'
import { computed, ref } from 'vue'
import Tip from './Tip.vue'
import { LvIcon } from '@lovince/icons/vue'
import { startDrag } from './dock'
import { fileGlyph } from './glyphs'
import { act, focusEditor, shell, type Tab } from './state'
import { menuItem, menuLine, menuPanel } from './ui'

const open = (tab: Tab) => {
  void act('switch', { id: tab.id })
  focusEditor()
}

const close = (tab: Tab) => void act('close', { id: tab.id })

type Group = 'others' | 'right' | 'saved' | 'all'

const target = ref<Tab | null>(null)
const tabs = computed(() => shell.state?.tabs ?? [])
const onRight = computed(() => {
  const index = tabs.value.findIndex((tab) => tab.id === target.value?.id)
  return index >= 0 && index < tabs.value.length - 1
})
const anySaved = computed(() => tabs.value.some((tab) => !tab.modified))

const onContext = (event: MouseEvent) => {
  const element = event.target instanceof HTMLElement ? event.target.closest<HTMLElement>('[data-tab]') : null
  target.value = tabs.value.find((tab) => String(tab.id) === element?.dataset.tab) ?? null
}

const closeGroup = (which: Group) => void act('close_group', { which, id: target.value?.id })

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
  <LvContextMenuRoot>
    <LvContextMenuTrigger as="div" @contextmenu.capture="onContext">
      <div class="flex h-9 overflow-x-auto overflow-y-hidden border-b border-border bg-card [scrollbar-width:none]" role="tablist" data-tour="tabs" aria-label="Open files">
        <div
          v-for="tab in tabs"
          :key="tab.id"
          :data-tab="tab.id"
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
    </LvContextMenuTrigger>
    <LvContextMenuPortal>
      <LvContextMenuContent :class="menuPanel" data-ui-keys>
        <template v-if="target">
          <LvContextMenuItem :class="menuItem" @select="close(target)">Close</LvContextMenuItem>
          <LvContextMenuItem :class="menuItem" :disabled="tabs.length < 2" @select="closeGroup('others')">Close Others</LvContextMenuItem>
          <LvContextMenuItem :class="menuItem" :disabled="!onRight" @select="closeGroup('right')">Close to the Right</LvContextMenuItem>
          <LvContextMenuSeparator :class="menuLine" />
        </template>
        <LvContextMenuItem :class="menuItem" :disabled="!anySaved" @select="closeGroup('saved')">Close Saved</LvContextMenuItem>
        <LvContextMenuItem :class="menuItem" :disabled="tabs.length === 0" @select="closeGroup('all')">Close All</LvContextMenuItem>
      </LvContextMenuContent>
    </LvContextMenuPortal>
  </LvContextMenuRoot>
</template>
