<script setup lang="ts">
import { dangerButton, outlineButton } from './ui'
import { LvButton } from '@lovince/ui-vue/button'
import {
  LvDialogContent,
  LvDialogDescription,
  LvDialogOverlay,
  LvDialogPortal,
  LvDialogRoot,
  LvDialogTitle,
} from '@lovince/ui-vue/dialog'
import { computed } from 'vue'
import { bin, files, relativePath } from './files'

const open = computed({
  get: () => files.binning !== null,
  set: (value: boolean) => {
    if (!value) files.binning = null
  },
})
</script>

<template>
  <LvDialogRoot v-model:open="open">
    <LvDialogPortal>
      <LvDialogOverlay class="glass-scrim fixed inset-0 z-40 bg-scrim/35" />
      <LvDialogContent class="glass-float fixed top-[30%] left-1/2 z-41 w-[min(420px,calc(100vw-48px))] -translate-x-1/2 rounded-lg border border-border bg-card p-5 text-foreground shadow-xl" data-ui-keys>
        <LvDialogTitle class="mb-2 text-[15px] font-semibold wrap-anywhere">Move {{ files.binning?.name }} to the bin?</LvDialogTitle>
        <LvDialogDescription class="mb-5 text-[13px]/normal wrap-anywhere text-muted-foreground">
          {{ files.binning ? relativePath(files.binning.path) : '' }}<template v-if="files.binning?.folder"> and everything in it</template>.
          You can restore it from the bin.
        </LvDialogDescription>
        <div class="flex justify-end gap-2">
          <LvButton :class="outlineButton" @click="open = false">Cancel</LvButton>
          <LvButton :class="dangerButton" @click="bin()">Move to Bin</LvButton>
        </div>
      </LvDialogContent>
    </LvDialogPortal>
  </LvDialogRoot>
</template>
