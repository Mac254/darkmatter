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
      <LvTooltipContent :side="side" :side-offset="6" class="glass-float z-60 flex max-w-[min(420px,calc(100vw-32px))] animate-fade-in items-center gap-2 rounded-sm border border-border-strong bg-card px-2 py-[5px] font-sans text-xs/[1.4] wrap-anywhere text-foreground shadow-md pointer-events-none motion-reduce:animate-none">
        <span>{{ label }}</span>
        <kbd v-if="keys" class="whitespace-nowrap text-[11px] text-muted-foreground">{{ keys }}</kbd>
      </LvTooltipContent>
    </LvTooltipPortal>
  </LvTooltipRoot>
</template>
