<script setup lang="ts">
import { computed } from 'vue'
import { dock, type Side } from './dock'

const sides: readonly Side[] = ['left', 'right', 'top', 'bottom']

const place: Readonly<Record<Side, string>> = {
  left: 'top-1.5 bottom-1.5 left-1.5 w-[calc(40%-9px)]',
  right: 'top-1.5 right-1.5 bottom-1.5 w-[calc(40%-9px)]',
  top: 'top-1.5 right-1.5 left-1.5 h-[calc(40%-9px)]',
  bottom: 'right-1.5 bottom-1.5 left-1.5 h-[calc(40%-9px)]',
}

const words = computed(() => {
  const moving = dock.moving
  if (!moving) return ''
  const where = { left: 'on the left', right: 'on the right', top: 'at the top', bottom: 'at the bottom' }
  if (!dock.side) return moving.kind === 'tab' ? `Drop near an edge to split ${moving.label}` : `Drop near an edge to move ${moving.label}`
  return moving.kind === 'tab' ? `Open ${moving.label} ${where[dock.side]}` : `Move ${moving.label} ${where[dock.side]}`
})
</script>

<template>
  <div
    v-if="dock.moving && dock.area"
    class="pointer-events-none fixed z-40"
    :style="{ left: `${dock.area.left}px`, top: `${dock.area.top}px`, width: `${dock.area.width}px`, height: `${dock.area.height}px` }"
    aria-hidden="true"
  >
    <div v-for="side in sides" :key="side" class="absolute rounded-md border-2 border-dashed transition-colors motion-reduce:transition-none" :class="[place[side], dock.side === side ? 'border-primary bg-primary/22' : 'border-transparent']" />
    <div class="absolute top-1/2 left-1/2 -translate-1/2 whitespace-nowrap rounded-full bg-card px-3 py-1.5 text-[13px] text-foreground shadow-lg" role="status">{{ words }}</div>
  </div>
</template>
