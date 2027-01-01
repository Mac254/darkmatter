<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { LvIcon } from '@lovince/icons/vue'
import { focusEditor, review, shell } from './state'

const answer = (choice: 'accept' | 'reject') => {
  void review(choice)
  focusEditor()
}
</script>

<template>
  <div v-if="shell.state?.claude.review" class="review" role="region" aria-label="Claude's suggested change">
    <LvIcon name="spark" :size="15" />
    <span class="text">Claude suggests a change to <strong>{{ shell.state.claude.review.file }}</strong></span>
    <LvButton class="reject" @click="answer('reject')">Reject</LvButton>
    <LvButton class="accept" @click="answer('accept')">
      <LvIcon name="success" :size="14" />Accept
    </LvButton>
  </div>
</template>

<style scoped>
.review {
  display: flex;
  align-items: center;
  gap: 10px;
  height: 40px;
  padding: 0 8px 0 14px;
  background: var(--lovince-color-accent-subtle);
  border-bottom: 1px solid var(--lovince-color-line);
  color: var(--lovince-color-fg);
  font-size: 13px;
}

.text {
  flex: 1;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

button {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 28px;
  padding: 0 14px;
  border-radius: 6px;
  font: inherit;
  font-weight: 600;
  cursor: pointer;
}

.reject {
  border: 1px solid var(--lovince-color-line-strong);
  background: transparent;
  color: inherit;
}

.reject:hover {
  background: var(--lovince-color-hover);
}

.accept {
  border: 0;
  background: var(--lovince-color-accent);
  color: var(--lovince-color-fg-on-accent);
}

.accept:hover {
  background: var(--lovince-color-accent-hover);
}
</style>
