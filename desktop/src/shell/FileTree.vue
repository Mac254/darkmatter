<script setup lang="ts">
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
    <LvContextMenuTrigger as="div" class="tree-area" @contextmenu.capture="onContext">
      <LvTreeRoot v-model="files.selected" v-model:expanded="files.expanded" class="tree" aria-label="Files" @keydown="onKey">
        <NameBox v-if="files.draft && files.draft.kind !== 'rename' && files.draft.parent === root" :depth="0" :folder="files.draft.kind === 'folder'" />
        <FileNode v-for="entry in files.children.get(root) ?? []" :key="entry.path" :entry="entry" />
      </LvTreeRoot>
    </LvContextMenuTrigger>
    <LvContextMenuPortal>
      <LvContextMenuContent class="menu" data-ui-keys>
        <LvContextMenuItem class="menu-item" @select="createHere('file')">New File…</LvContextMenuItem>
        <LvContextMenuItem class="menu-item" @select="createHere('folder')">New Folder…</LvContextMenuItem>
        <template v-if="target">
          <LvContextMenuSeparator class="menu-line" />
          <LvContextMenuItem class="menu-item" @select="target && startRename(target)">
            Rename…<kbd>F2</kbd>
          </LvContextMenuItem>
          <LvContextMenuItem class="menu-item danger" @select="target && askBin(target)">
            Move to Bin<kbd>Delete</kbd>
          </LvContextMenuItem>
          <LvContextMenuSeparator class="menu-line" />
          <LvContextMenuItem class="menu-item" @select="target && copyPath(target.path, false)">Copy Path</LvContextMenuItem>
          <LvContextMenuItem class="menu-item" @select="target && copyPath(target.path, true)">Copy Relative Path</LvContextMenuItem>
        </template>
      </LvContextMenuContent>
    </LvContextMenuPortal>
  </LvContextMenuRoot>
</template>

<style scoped>
.tree-area {
  min-height: 100%;
}

.tree {
  margin: 0;
  padding: 4px 0;
  list-style: none;
}
</style>

<style>
.menu {
  z-index: 50;
  min-width: 200px;
  padding: 4px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 8px;
  background: var(--lovince-color-surface-raised);
  box-shadow: var(--lovince-shadow-lg);
  color: var(--lovince-color-fg);
  font: 13px var(--lovince-font-sans);
  outline: none;
}

.menu-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  height: 28px;
  padding: 0 10px;
  border-radius: 5px;
  cursor: pointer;
  outline: none;
}

.menu-item[data-highlighted] {
  background: var(--lovince-color-accent-subtle);
}

.menu-item.danger {
  color: var(--lovince-color-danger-ink);
}

.menu-item kbd {
  color: var(--lovince-color-fg-subtle);
  font: 11px var(--lovince-font-sans);
}

.menu-line {
  height: 1px;
  margin: 4px 6px;
  background: var(--lovince-color-line);
}
</style>
