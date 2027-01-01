<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import Tip from './Tip.vue'
import { computed } from 'vue'
import { claude, run, shell } from './state'

const item = 'inline-flex h-[22px] items-center gap-1.5 whitespace-nowrap rounded-sm px-2'
const button = `${item} cursor-pointer hover:bg-hover hover:text-foreground`

const language = computed(() => {
  const type = shell.state?.file.filetype ?? ''
  const names: Readonly<Record<string, string>> = {
    typescript: 'TypeScript',
    typescriptreact: 'TypeScript React',
    javascript: 'JavaScript',
    javascriptreact: 'JavaScript React',
    vue: 'Vue',
    svelte: 'Svelte',
    css: 'CSS',
    scss: 'SCSS',
    html: 'HTML',
    json: 'JSON',
    markdown: 'Markdown',
    lua: 'Lua',
    rust: 'Rust',
    python: 'Python',
  }
  return names[type] ?? (type ? type[0]?.toUpperCase() + type.slice(1) : '')
})
</script>

<template>
  <footer v-if="shell.state" class="flex h-[26px] items-center border-t border-border bg-card px-1.5 text-xs text-muted-foreground" data-tour="status" data-glass="bar" aria-label="Status">
    <Tip label="Switch branch" side="top">
      <LvButton :class="button" @click="run('Git', 'Switch Branch')">
        <span class="font-icons" aria-hidden="true">&#xe725;</span>{{ shell.state.branch ?? 'No branch' }}
      </LvButton>
    </Tip>
    <Tip :label="`${shell.state.problems.errors} errors and ${shell.state.problems.warnings} warnings. Show the list.`" side="top">
      <LvButton :class="button" @click="run('View', 'Problems')">
        <span class="text-destructive-ink">✕ {{ shell.state.problems.errors }}</span>
        <span class="text-warning">⚠ {{ shell.state.problems.warnings }}</span>
      </LvButton>
    </Tip>
    <span class="flex-1" />
    <span v-if="!shell.state.welcome && shell.state.file.editing" :class="item">Ln {{ shell.cursor.line }}, Col {{ shell.cursor.column }}</span>
    <span v-if="language && !shell.state.welcome && shell.state.file.editing" :class="item">{{ language }}</span>
    <Tip v-if="shell.state.tools.length" :label="`Language tools: ${shell.state.tools.join(', ')}`" side="top">
    <span :class="item" tabindex="0">
      <span class="size-[7px] rounded-full bg-success" aria-hidden="true" />{{ shell.state.tools.length === 1 ? shell.state.tools[0] : `${shell.state.tools.length} language tools` }}
    </span>
    </Tip>
    <Tip :label="shell.state.claude.connected ? 'Claude can see your editor' : 'Claude is not connected. Open it.'" keys="Alt C" side="top">
      <LvButton :class="button" @click="claude('toggle')">
        <span class="size-[7px] rounded-full" :class="shell.state.claude.connected ? 'bg-success' : 'bg-subtle-foreground'" aria-hidden="true" />Claude
      </LvButton>
    </Tip>
    <span :class="[item, 'tabular-nums']">{{ shell.state.mode }}</span>
  </footer>
</template>
