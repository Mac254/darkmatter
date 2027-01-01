<script setup lang="ts">
import { toneText } from './ui'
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
  <LvTreeItem v-slot="{ expanded, selected, depth, toggle }" :value="entry.path" class="list-none outline-none focus-visible:[&>div]:outline focus-visible:[&>div]:-outline-offset-1 focus-visible:[&>div]:outline-ring">
    <NameBox v-if="renaming()" :depth="depth - 1" :folder="entry.folder" />
    <div v-else class="flex h-6 cursor-pointer items-center gap-1.5 whitespace-nowrap pr-2 text-[13px] text-foreground" :class="selected ? 'bg-primary-subtle' : 'hover:bg-hover'" :style="{ paddingLeft: `${depth * 12 - 4}px` }" @click="activate(toggle)" @dblclick="edit">
      <span class="inline-block w-2.5 text-center text-muted-foreground transition-transform motion-reduce:transition-none" :class="{ 'rotate-90': expanded, invisible: !entry.folder }" aria-hidden="true">›</span>
      <span class="w-4 text-center font-icons" :style="{ color: fileGlyph(entry).color }" aria-hidden="true">{{ fileGlyph(entry, expanded).icon }}</span>
      <span class="truncate" :class="toneText(mark()?.tone)">{{ entry.name }}</span>
      <span v-if="mark() && entry.folder" class="mr-0.5 ml-auto size-1.5 flex-none rounded-full bg-current" :class="toneText(mark()?.tone)" aria-hidden="true" />
      <span v-else-if="mark()" class="ml-auto pl-2 text-[11px] font-semibold" :class="toneText(mark()?.tone)" aria-hidden="true">{{ mark()?.short }}</span>
    </div>
    <LvTreeGroup v-if="entry.folder" class="m-0 p-0">
      <NameBox v-if="creatingHere()" :depth="depth" :folder="files.draft?.kind === 'folder'" />
      <FileNode v-for="child in files.children.get(entry.path) ?? []" :key="child.path" :entry="child" />
    </LvTreeGroup>
  </LvTreeItem>
</template>
