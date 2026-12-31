<script setup lang="ts">
import { LvTooltipContent, LvTooltipPortal, LvTooltipRoot, LvTooltipTrigger } from '@lovince/ui-vue/tooltip'

withDefaults(
  defineProps<{
    readonly label: string
    readonly keys?: string
    readonly side?: 'top' | 'bottom' | 'left' | 'right'
  }>(),
  { keys: '', side: 'bottom' },
)
</script>

<template>
  <LvTooltipRoot :open-delay="250" :close-delay="0">
    <LvTooltipTrigger as-child>
      <slot />
    </LvTooltipTrigger>
    <LvTooltipPortal>
      <LvTooltipContent :side="side" :side-offset="6" class="tip">
        <span>{{ label }}</span>
        <kbd v-if="keys" class="tip-keys">{{ keys }}</kbd>
      </LvTooltipContent>
    </LvTooltipPortal>
  </LvTooltipRoot>
</template>

<style>
.tip {
  z-index: 60;
  display: flex;
  align-items: center;
  gap: 8px;
  max-width: min(420px, calc(100vw - 32px));
  overflow-wrap: anywhere;
  padding: 5px 8px;
  border: 1px solid var(--lovince-color-line-strong);
  border-radius: 6px;
  background: var(--lovince-color-surface-raised);
  box-shadow: var(--lovince-shadow-md);
  color: var(--lovince-color-fg);
  font: 12px/1.4 var(--lovince-font-sans);
  pointer-events: none;
  animation: tip-in 120ms ease-out;
}

.tip-keys {
  color: var(--lovince-color-fg-muted);
  font: 11px var(--lovince-font-sans);
  white-space: nowrap;
}

@keyframes tip-in {
  from {
    opacity: 0;
  }
}

@media (prefers-reduced-motion: reduce) {
  .tip {
    animation: none;
  }
}
</style>
