<script setup lang="ts">
import { computed } from 'vue'
import type { Palette } from './gallery'

const props = defineProps<{ palette: Palette }>()

type Role = 'ink' | 'quiet' | 'accent' | 'string' | 'keyword' | 'number' | 'type'

const code: readonly (readonly (readonly [string, Role])[])[] = [
  [['import', 'keyword'], [' { cart } ', 'ink'], ['from', 'keyword'], [" './store'", 'string']],
  [['// add up the basket', 'quiet']],
  [['export function ', 'keyword'], ['total', 'accent'], ['(items: ', 'ink'], ['Item', 'type'], ['[]) {', 'ink']],
  [['  const ', 'keyword'], ['tax = ', 'ink'], ['0.16', 'number']],
  [['  return ', 'keyword'], ['items.', 'ink'], ['reduce', 'accent'], ['((sum, item) =>', 'ink']],
  [['    sum + item.price * ', 'ink'], ['(1 + tax)', 'number'], [', ', 'ink'], ['0', 'number'], [')', 'ink']],
  [['}', 'ink']],
  [['cart.', 'ink'], ['on', 'accent'], ['(', 'ink'], ["'change'", 'string'], [', total)', 'ink']],
]

const files = ['store.ts', 'total.ts', 'cart.vue', 'App.vue', 'main.ts']

const colors = computed(() => props.palette)
</script>

<template>
  <div class="flex aspect-[16/10] w-full flex-col overflow-hidden rounded-md border text-left font-mono text-[7.5px]/[1.55] select-none" :style="{ background: colors.page, borderColor: colors.line, color: colors.ink }" aria-hidden="true">
    <div class="flex h-[10%] shrink-0 items-center gap-1 px-2" :style="{ background: colors.panel, borderBottom: `1px solid ${colors.line}` }">
      <span class="size-1.5 rounded-full" :style="{ background: colors.quiet }" />
      <span class="size-1.5 rounded-full" :style="{ background: colors.quiet }" />
      <span class="size-1.5 rounded-full" :style="{ background: colors.quiet }" />
      <span class="mx-auto h-1.5 w-1/3 rounded-full" :style="{ background: colors.line }" />
    </div>
    <div class="flex min-h-0 flex-1">
      <div class="flex w-[26%] shrink-0 flex-col gap-px py-1.5" :style="{ background: colors.panel, borderRight: `1px solid ${colors.line}` }">
        <span v-for="(file, index) in files" :key="file" class="truncate px-2" :style="index === 1 ? { color: colors.ink, background: colors.line } : { color: colors.quiet }">{{ file }}</span>
      </div>
      <div class="flex min-w-0 flex-1 flex-col">
        <div class="flex h-[13%] shrink-0 items-end" :style="{ background: colors.panel }">
          <span class="truncate px-2 pb-0.5" :style="{ color: colors.quiet }">store.ts</span>
          <span class="truncate px-2 pb-0.5" :style="{ color: colors.ink, background: colors.page, boxShadow: `inset 0 1px 0 ${colors.accent}` }">total.ts</span>
        </div>
        <div class="min-h-0 flex-1 overflow-hidden py-1">
          <div v-for="(line, row) in code" :key="row" class="flex whitespace-pre" :style="row === 4 ? { background: colors.panel } : undefined">
            <span class="w-5 shrink-0 pr-1.5 text-right" :style="{ color: colors.quiet }">{{ row + 1 }}</span>
            <span class="overflow-hidden whitespace-pre"><span v-for="(token, index) in line" :key="index" :style="{ color: colors[token[1]] }">{{ token[0] }}</span></span>
          </div>
        </div>
      </div>
    </div>
    <div class="flex h-[7%] shrink-0 items-center gap-2 px-2" :style="{ background: colors.panel, borderTop: `1px solid ${colors.line}`, color: colors.quiet }">
      <span class="size-1.5 rounded-full" :style="{ background: colors.accent }" />
      <span>main</span>
      <span class="ml-auto">TypeScript</span>
    </div>
  </div>
</template>
