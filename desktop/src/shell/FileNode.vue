<script setup lang="ts">
import { LvTreeGroup, LvTreeItem } from '@lovince/ui-vue/tree'
import NameBox from './NameBox.vue'
import { files } from './files'
import { marks } from './git'
import { fileGlyph } from './glyphs'
import { act, focusEditor, type Entry } from './state'

const props = defineProps<{ readonly entry: Entry }>()

const activate = (toggle: () => void) => {
  if (props.entry.folder) return toggle()
  void act('open_file', { path: props.entry.path })
}

const edit = () => {
  if (props.entry.folder) return
  void act('open_file', { path: props.entry.path })
  focusEditor()
}

const mark = () => (props.entry.folder ? marks.value.folders : marks.value.files).get(props.entry.path)

const renaming = () => files.draft?.kind === 'rename' && files.draft.entry.path === props.entry.path
const creatingHere = () => files.draft !== null && files.draft.kind !== 'rename' && files.draft.parent === props.entry.path
</script>

<template>
  <LvTreeItem v-slot="{ expanded, selected, depth, toggle }" :value="entry.path" class="node">
    <NameBox v-if="renaming()" :depth="depth - 1" :folder="entry.folder" />
    <div v-else class="row" :class="{ selected }" :style="{ paddingLeft: `${depth * 12 - 4}px` }" @click="activate(toggle)" @dblclick="edit">
      <span class="twisty" :class="{ open: expanded, hidden: !entry.folder }" aria-hidden="true">›</span>
      <span class="glyph" :style="{ color: fileGlyph(entry).color }" aria-hidden="true">{{ fileGlyph(entry, expanded).icon }}</span>
      <span class="name" :class="mark()?.tone">{{ entry.name }}</span>
      <span v-if="mark() && entry.folder" class="dot" :class="mark()?.tone" aria-hidden="true" />
      <span v-else-if="mark()" class="mark" :class="mark()?.tone" aria-hidden="true">{{ mark()?.short }}</span>
    </div>
    <LvTreeGroup v-if="entry.folder" class="group">
      <NameBox v-if="creatingHere()" :depth="depth" :folder="files.draft?.kind === 'folder'" />
      <FileNode v-for="child in files.children.get(entry.path) ?? []" :key="child.path" :entry="child" />
    </LvTreeGroup>
  </LvTreeItem>
</template>

<style scoped>
.node {
  list-style: none;
  outline: none;
}

.group {
  margin: 0;
  padding: 0;
}

.row {
  display: flex;
  align-items: center;
  gap: 6px;
  height: 24px;
  padding-right: 8px;
  color: var(--lovince-color-fg);
  font-size: 13px;
  cursor: pointer;
  white-space: nowrap;
}

.node:focus-visible > .row {
  outline: 1px solid var(--lovince-color-focus-ring);
  outline-offset: -1px;
}

.row:hover {
  background: var(--lovince-color-hover);
}

.row.selected {
  background: var(--lovince-color-accent-subtle);
}

.twisty {
  display: inline-block;
  width: 10px;
  color: var(--lovince-color-fg-muted);
  text-align: center;
  transition: transform 120ms ease;
}

.twisty.open {
  transform: rotate(90deg);
}

.twisty.hidden {
  visibility: hidden;
}

.glyph {
  width: 16px;
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
  text-align: center;
}

.name {
  overflow: hidden;
  text-overflow: ellipsis;
}

.mark {
  margin-left: auto;
  padding-left: 8px;
  font-size: 11px;
  font-weight: 600;
}

.dot {
  flex: none;
  width: 6px;
  height: 6px;
  margin-right: 2px;
  margin-left: auto;
  border-radius: 50%;
  background: currentColor;
}

.warning {
  color: var(--lovince-color-warning-ink);
}

.success {
  color: var(--lovince-color-success-ink);
}

.danger {
  color: var(--lovince-color-danger-ink);
}

.accent {
  color: var(--lovince-color-accent-ink);
}

@media (prefers-reduced-motion: reduce) {
  .twisty {
    transition: none;
  }
}
</style>
