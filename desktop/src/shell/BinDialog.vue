<script setup lang="ts">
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
      <LvDialogOverlay class="bin-overlay" />
      <LvDialogContent class="bin" data-ui-keys>
        <LvDialogTitle class="bin-title">Move {{ files.binning?.name }} to the bin?</LvDialogTitle>
        <LvDialogDescription class="bin-text">
          {{ files.binning ? relativePath(files.binning.path) : '' }}<template v-if="files.binning?.folder"> and everything in it</template>.
          You can restore it from the bin.
        </LvDialogDescription>
        <div class="bin-actions">
          <LvButton class="bin-cancel" @click="open = false">Cancel</LvButton>
          <LvButton class="bin-confirm" @click="bin()">Move to Bin</LvButton>
        </div>
      </LvDialogContent>
    </LvDialogPortal>
  </LvDialogRoot>
</template>

<style>
.bin-overlay {
  position: fixed;
  inset: 0;
  z-index: 40;
  background: color-mix(in oklch, var(--lovince-color-scrim) 35%, transparent);
}

.bin {
  position: fixed;
  left: 50%;
  top: 30%;
  z-index: 41;
  width: min(420px, calc(100vw - 48px));
  translate: -50% 0;
  padding: 20px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 12px;
  background: var(--lovince-color-surface-raised);
  box-shadow: var(--lovince-shadow-xl);
  color: var(--lovince-color-fg);
}

.bin-title {
  margin: 0 0 8px;
  font-size: 15px;
  font-weight: 600;
  overflow-wrap: anywhere;
}

.bin-text {
  margin: 0 0 20px;
  color: var(--lovince-color-fg-muted);
  font-size: 13px;
  line-height: 1.5;
  overflow-wrap: anywhere;
}

.bin-actions {
  display: flex;
  justify-content: flex-end;
  gap: 8px;
}

.bin-actions button {
  height: 30px;
  padding: 0 14px;
  border-radius: 6px;
  font: inherit;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}

.bin-cancel {
  border: 1px solid var(--lovince-color-line-strong);
  background: transparent;
  color: inherit;
}

.bin-cancel:hover {
  background: var(--lovince-color-hover);
}

.bin-confirm {
  border: 0;
  background: var(--lovince-color-danger);
  color: #fff;
}
</style>
