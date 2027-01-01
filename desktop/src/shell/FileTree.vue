<script setup lang="ts">
import { menuItem, menuKeys, menuLine, menuPanel } from './ui'
import {
  LvContextMenuContent,
  LvContextMenuItem,
  LvContextMenuPortal,
  LvContextMenuRoot,
  LvContextMenuSeparator,
  LvContextMenuTrigger,
} from '@lovince/ui-vue/context-menu'
import { LvTreeRoot } from '@lovince/ui-vue/tree'
import { ref, watch } from 'vue'
import FileNode from './FileNode.vue'
import NameBox from './NameBox.vue'
import { askBin, copyPath, entryOf, files, load, reset, startCreate, startRename } from './files'
import { act, focusEditor, shell, type Entry } from './state'

const props = defineProps<{ readonly root: string }>()

const target = ref<Entry | null>(null)

watch(() => props.root, reset, { immediate: true })

watch(
  () => files.expanded,
  (now) => {
    for (const folder of now) if (!files.children.has(folder)) void load(folder)
  },
)

watch(
  () => shell.state?.file.path,
  (path) => {
    if (path && files.kinds.has(path)) files.selected = path
  },
)

const pathFrom = (event: Event) => {
  const element = event.target instanceof Element ? event.target.closest('[role="treeitem"]') : null
  return element instanceof HTMLElement ? element.dataset.value : undefined
}

const onKey = (event: KeyboardEvent) => {
  if (event.target instanceof HTMLInputElement) return
  const path = pathFrom(event)
  const entry = path ? entryOf(path) : null
  if (!entry) return
  if (event.key === 'Enter' && !entry.folder) {
    void act('open_file', { path: entry.path })
    focusEditor()
  } else if (event.key === 'F2') {
    event.preventDefault()
    startRename(entry)
  } else if (event.key === 'Delete') {
    event.preventDefault()
    askBin(entry)
  }
}

const onContext = (event: MouseEvent) => {
  const path = pathFrom(event)
  target.value = path ? entryOf(path) : null
  if (path) files.selected = path
}

const createHere = (kind: 'file' | 'folder') => startCreate(kind, target.value?.path ?? props.root)
</script>

<template>
  <LvContextMenuRoot>
    <LvContextMenuTrigger as="div" class="min-h-full" @contextmenu.capture="onContext">
      <LvTreeRoot v-model="files.selected" v-model:expanded="files.expanded" class="m-0 list-none py-1" aria-label="Files" @keydown="onKey">
        <NameBox v-if="files.draft && files.draft.kind !== 'rename' && files.draft.parent === root" :depth="0" :folder="files.draft.kind === 'folder'" />
        <FileNode v-for="entry in files.children.get(root) ?? []" :key="entry.path" :entry="entry" />
      </LvTreeRoot>
    </LvContextMenuTrigger>
    <LvContextMenuPortal>
      <LvContextMenuContent :class="menuPanel" data-ui-keys>
        <LvContextMenuItem :class="menuItem" @select="createHere('file')">New File…</LvContextMenuItem>
        <LvContextMenuItem :class="menuItem" @select="createHere('folder')">New Folder…</LvContextMenuItem>
        <template v-if="target">
          <LvContextMenuSeparator :class="menuLine" />
          <LvContextMenuItem :class="menuItem" @select="target && startRename(target)">
            Rename…<kbd :class="menuKeys">F2</kbd>
          </LvContextMenuItem>
          <LvContextMenuItem :class="[menuItem, 'text-destructive-ink']" @select="target && askBin(target)">
            Move to Bin<kbd :class="menuKeys">Delete</kbd>
          </LvContextMenuItem>
          <LvContextMenuSeparator :class="menuLine" />
          <LvContextMenuItem :class="menuItem" @select="target && copyPath(target.path, false)">Copy Path</LvContextMenuItem>
          <LvContextMenuItem :class="menuItem" @select="target && copyPath(target.path, true)">Copy Relative Path</LvContextMenuItem>
        </template>
      </LvContextMenuContent>
    </LvContextMenuPortal>
  </LvContextMenuRoot>
</template>
