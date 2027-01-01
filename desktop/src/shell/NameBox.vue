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
  <div v-if="files.draft" class="flex items-start gap-1.5 py-px pr-2" :style="{ paddingLeft: `${props.depth * 12 + 8}px` }" @click.stop @mousedown.stop>
    <span class="mt-[3px] w-4 text-center font-icons text-muted-foreground" aria-hidden="true">{{ props.folder ? '\u{f07b}' : '\u{f15b}' }}</span>
    <div class="min-w-0 flex-1">
      <input
        ref="input"
        v-model="files.draft.value"
        class="box-border h-[22px] w-full rounded-sm border bg-background px-1.5 font-sans text-[13px] text-foreground outline-none"
        :class="files.draft.error ? 'border-destructive-ink' : 'border-ring'"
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
      <p v-if="files.draft.error" id="namebox-error" class="mt-0.5 mb-1 whitespace-normal rounded-sm bg-[color-mix(in_oklch,var(--color-destructive-ink)_18%,var(--color-background))] px-1.5 py-1 text-xs text-foreground" role="alert">{{ files.draft.error }}</p>
    </div>
  </div>
</template>
