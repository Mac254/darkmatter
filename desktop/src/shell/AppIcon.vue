<script lang="ts">
export const ownPaths = {
  branch: ['M6 3v12', 'M6 21a3 3 0 1 0 0-6 3 3 0 0 0 0 6z', 'M18 9a3 3 0 1 0 0-6 3 3 0 0 0 0 6z', 'M18 9a9 9 0 0 1-9 9'],
  extensions: ['M4 13h6v7H4z', 'M13 13h7v7h-7z', 'M4 4h6v6H4z', 'M17 2.5L21.5 7L17 11.5L12.5 7z'],
  refresh: ['M20 12a8 8 0 1 1-2.34-5.66', 'M20 4v5h-5'],
  newFile: ['M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z', 'M14 3v5h5', 'M12 11v6', 'M9 14h6'],
  newFolder: ['M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z', 'M12 10v6', 'M9 13h6'],
  collapse: ['M7 20l5-5 5 5', 'M7 4l5 5 5-5'],
  play: ['M7 4.5v15a1 1 0 0 0 1.5.86l12-7.5a1 1 0 0 0 0-1.72l-12-7.5A1 1 0 0 0 7 4.5z'],
  terminal: ['M4 17l6-5-6-5', 'M12 19h8'],
  map: ['M6 8a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', 'M18 8a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', 'M12 20a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', 'M7.5 7.5l3.5 8.5', 'M16.5 7.5l-3.5 8.5', 'M8 6h8'],
  save: ['M5 4h11l3 3v12a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1z', 'M8 4v5h7V4', 'M8 20v-6h8v6'],
  saveAll: ['M8 3h9l3 3v10', 'M4 7h10l2 2v11H4z', 'M7 7v4h6V7'],
  outline: ['M9 6h11', 'M9 12h11', 'M9 18h11', 'M4 6h1', 'M4 12h1', 'M4 18h1'],
  bug: ['M9 9a3 3 0 0 1 6 0v6a3 3 0 0 1-6 0z', 'M12 9v9', 'M4 12h5', 'M15 12h5', 'M5 7l4 2', 'M19 7l-4 2', 'M5 18l4-2', 'M19 18l-4-2', 'M10 5l-1-2', 'M14 5l1-2'],
  breakpoint: ['M12 7a5 5 0 1 0 0 10 5 5 0 0 0 0-10z'],
  pull: ['M12 4v12', 'M7 11l5 5 5-5', 'M5 20h14'],
  push: ['M12 20V8', 'M7 13l5-5 5 5', 'M5 4h14'],
} as const

export type OwnIcon = keyof typeof ownPaths
</script>

<script setup lang="ts">
import { LvIcon } from '@lovince/icons/vue'
import type { IconName } from '@lovince/icons'
import { computed } from 'vue'

const props = withDefaults(defineProps<{ readonly name: IconName | OwnIcon; readonly size?: number }>(), { size: 16 })

const isOwn = (name: IconName | OwnIcon): name is OwnIcon => name in ownPaths
const own = computed(() => (isOwn(props.name) ? ownPaths[props.name] : null))
const shared = computed(() => (isOwn(props.name) ? null : props.name))
</script>

<template>
  <svg
    v-if="own"
    :width="size"
    :height="size"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="2"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
    class="app-icon"
  >
    <path v-for="d in own" :key="d" :d="d" />
  </svg>
  <LvIcon v-else-if="shared" :name="shared" :size="size" />
</template>

<style scoped>
.app-icon {
  flex: none;
}
</style>
