<script setup lang="ts">
import { nextTick, onMounted, ref } from 'vue'
import { cancelDraft, commitDraft, files } from './files'

const props = defineProps<{ readonly depth: number; readonly folder: boolean }>()
const input = ref<HTMLInputElement>()

onMounted(async () => {
  await nextTick()
  const field = input.value
  if (!field) return
  field.focus()
  const draft = files.draft
  if (draft?.kind === 'rename' && !draft.entry.folder) {
    const dot = draft.value.lastIndexOf('.')
    field.setSelectionRange(0, dot > 0 ? dot : draft.value.length)
  } else {
    field.select()
  }
})

const onKey = (event: KeyboardEvent) => {
  event.stopPropagation()
  if (event.key === 'Enter') {
    event.preventDefault()
    void commitDraft()
  } else if (event.key === 'Escape') {
    event.preventDefault()
    cancelDraft()
  }
}

const onInput = () => {
  if (files.draft) files.draft.error = ''
}

const onBlur = () => {
  const draft = files.draft
  if (!draft) return
  if (draft.value.trim() === '' || draft.error) return cancelDraft()
  void commitDraft()
}

const placeholder = () => {
  const draft = files.draft
  if (draft?.kind === 'folder') return 'Folder name'
  if (draft?.kind === 'file') return 'File name, or a path like src/Cart.vue'
  return ''
}
</script>

<template>
  <div v-if="files.draft" class="namebox" :style="{ paddingLeft: `${props.depth * 12 + 8}px` }" @click.stop @mousedown.stop>
    <span class="glyph" aria-hidden="true">{{ props.folder ? '\u{f07b}' : '\u{f15b}' }}</span>
    <div class="field">
      <input
        ref="input"
        v-model="files.draft.value"
        class="input"
        :class="{ invalid: files.draft.error }"
        :placeholder="placeholder()"
        :aria-label="files.draft.kind === 'rename' ? 'New name' : placeholder()"
        :aria-invalid="files.draft.error !== ''"
        aria-describedby="namebox-error"
        spellcheck="false"
        autocomplete="off"
        data-ui-keys
        @keydown="onKey"
        @input="onInput"
        @blur="onBlur"
      />
      <p v-if="files.draft.error" id="namebox-error" class="error-text" role="alert">{{ files.draft.error }}</p>
    </div>
  </div>
</template>

<style scoped>
.namebox {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  padding: 1px 8px 1px 0;
}

.glyph {
  width: 16px;
  margin-top: 3px;
  color: var(--lovince-color-fg-muted);
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
  text-align: center;
}

.field {
  flex: 1;
  min-width: 0;
}

.input {
  box-sizing: border-box;
  width: 100%;
  height: 22px;
  padding: 0 6px;
  border: 1px solid var(--lovince-color-focus-ring);
  border-radius: 4px;
  outline: none;
  background: var(--lovince-color-surface);
  color: var(--lovince-color-fg);
  font: 13px var(--lovince-font-sans);
}

.input.invalid {
  border-color: var(--lovince-color-danger-ink);
}

.error-text {
  margin: 2px 0 4px;
  padding: 4px 6px;
  border-radius: 4px;
  background: color-mix(in oklch, var(--lovince-color-danger-ink) 18%, var(--lovince-color-surface));
  color: var(--lovince-color-fg);
  font-size: 12px;
  white-space: normal;
}
</style>
