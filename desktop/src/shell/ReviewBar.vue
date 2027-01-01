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
  <div v-if="shell.state?.claude.review" class="flex h-10 items-center gap-2.5 border-b border-border bg-primary-subtle pr-2 pl-3.5 text-[13px] text-foreground" role="region" aria-label="Claude's suggested change">
    <LvIcon name="spark" :size="15" />
    <span class="flex-1 truncate">Claude suggests a change to <strong>{{ shell.state.claude.review.file }}</strong></span>
    <LvButton class="inline-flex h-7 cursor-pointer items-center gap-1.5 rounded-md border border-border-strong px-3.5 font-semibold hover:bg-hover" @click="answer('reject')">Reject</LvButton>
    <LvButton class="inline-flex h-7 cursor-pointer items-center gap-1.5 rounded-md bg-primary px-3.5 font-semibold text-primary-foreground hover:bg-primary-hover" @click="answer('accept')">
      <LvIcon name="success" :size="14" />Accept
    </LvButton>
  </div>
</template>
