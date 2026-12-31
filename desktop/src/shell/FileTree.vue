<script setup lang="ts">
import { invoke } from '@tauri-apps/api/core'
import { LvTreeRoot } from '@lovince/ui-vue/tree'
import { reactive, ref, watch } from 'vue'
import FileNode from './FileNode.vue'
import { act, focusEditor, shell, type Entry } from './state'

const props = defineProps<{ readonly root: string }>()

const children = reactive(new Map<string, readonly Entry[]>())
const expanded = ref<string[]>([])
const selected = ref<string>()

const load = async (folder: string) => {
  children.set(folder, await invoke<Entry[]>('list_folder', { path: folder }).catch(() => []))
}

const refresh = () => {
  const open = [props.root, ...expanded.value]
  for (const folder of open) void load(folder)
}

watch(
  () => props.root,
  () => {
    children.clear()
    expanded.value = []
    void load(props.root)
  },
  { immediate: true },
)

watch(expanded, (now, before) => {
  for (const folder of now) if (!before?.includes(folder) && !children.has(folder)) void load(folder)
})

const kinds = new Map<string, boolean>()

const remember = (entries: readonly Entry[]) => {
  for (const entry of entries) kinds.set(entry.path, entry.folder)
  return entries
}

watch(
  () => shell.state?.file.path,
  (path) => {
    if (path && kinds.has(path)) selected.value = path
  },
)

const openFocused = (event: KeyboardEvent) => {
  const item = event.target instanceof HTMLElement ? event.target.closest('[role="treeitem"]') : null
  const path = item instanceof HTMLElement ? item.dataset.value : undefined
  if (!path || kinds.get(path) !== false) return
  void act('open_file', { path })
  focusEditor()
}

defineExpose({ refresh })
</script>

<template>
  <LvTreeRoot v-model="selected" v-model:expanded="expanded" class="tree" aria-label="Files" @keydown.enter="openFocused">
    <FileNode
      v-for="entry in remember(children.get(root) ?? [])"
      :key="entry.path"
      :entry="entry"
      :children="children"
      :remember="remember"
    />
  </LvTreeRoot>
</template>

<style scoped>
.tree {
  margin: 0;
  padding: 4px 0;
  list-style: none;
}
</style>
