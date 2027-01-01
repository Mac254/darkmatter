<script setup lang="ts">
import { computed } from 'vue'
import { dock, type Side } from './dock'

const sides: readonly Side[] = ['left', 'right', 'top', 'bottom']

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
    class="drop"
    :style="{ left: `${dock.area.left}px`, top: `${dock.area.top}px`, width: `${dock.area.width}px`, height: `${dock.area.height}px` }"
    aria-hidden="true"
  >
    <div v-for="side in sides" :key="side" class="zone" :class="[side, { on: dock.side === side }]" />
    <div class="label" role="status">{{ words }}</div>
  </div>
</template>

<style scoped>
.drop {
  position: fixed;
  z-index: 40;
  pointer-events: none;
}

.zone {
  position: absolute;
  border: 2px dashed transparent;
  border-radius: 8px;
  transition: background 120ms ease, border-color 120ms ease;
}

.zone.left {
  inset: 6px auto 6px 6px;
  width: calc(40% - 9px);
}

.zone.right {
  inset: 6px 6px 6px auto;
  width: calc(40% - 9px);
}

.zone.top {
  inset: 6px 6px auto 6px;
  height: calc(40% - 9px);
}

.zone.bottom {
  inset: auto 6px 6px 6px;
  height: calc(40% - 9px);
}

.zone.on {
  border-color: var(--lovince-color-accent);
  background: color-mix(in oklch, var(--lovince-color-accent) 22%, transparent);
}

.label {
  position: absolute;
  top: 50%;
  left: 50%;
  padding: 6px 12px;
  border-radius: 999px;
  background: var(--lovince-color-surface-raised);
  box-shadow: 0 4px 16px rgb(0 0 0 / 0.35);
  color: var(--lovince-color-fg);
  font-size: 13px;
  white-space: nowrap;
  transform: translate(-50%, -50%);
}

@media (prefers-reduced-motion: reduce) {
  .zone {
    transition: none;
  }
}
</style>
