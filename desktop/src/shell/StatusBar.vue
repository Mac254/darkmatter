<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import Tip from './Tip.vue'
import { computed } from 'vue'
import { claude, run, shell } from './state'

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
  <footer v-if="shell.state" class="status" data-tour="status" aria-label="Status">
    <Tip label="Switch branch" side="top">
      <LvButton class="item" @click="run('Git', 'Switch Branch')">
        <span class="glyph" aria-hidden="true">&#xe725;</span>{{ shell.state.branch ?? 'No branch' }}
      </LvButton>
    </Tip>
    <Tip :label="`${shell.state.problems.errors} errors and ${shell.state.problems.warnings} warnings. Show the list.`" side="top">
      <LvButton class="item" @click="run('View', 'Problems')">
        <span class="count error">✕ {{ shell.state.problems.errors }}</span>
        <span class="count warning">⚠ {{ shell.state.problems.warnings }}</span>
      </LvButton>
    </Tip>
    <span class="spacer" />
    <span v-if="!shell.state.welcome && shell.state.file.editing" class="item plain">Ln {{ shell.cursor.line }}, Col {{ shell.cursor.column }}</span>
    <span v-if="language && !shell.state.welcome && shell.state.file.editing" class="item plain">{{ language }}</span>
    <Tip v-if="shell.state.tools.length" :label="`Language tools: ${shell.state.tools.join(', ')}`" side="top">
    <span class="item plain" tabindex="0">
      <span class="ready" aria-hidden="true" />{{ shell.state.tools.length === 1 ? shell.state.tools[0] : `${shell.state.tools.length} language tools` }}
    </span>
    </Tip>
    <Tip :label="shell.state.claude.connected ? 'Claude can see your editor' : 'Claude is not connected. Open it.'" keys="Alt C" side="top">
      <LvButton class="item" @click="claude('toggle')">
        <span class="ready" :class="{ off: !shell.state.claude.connected }" aria-hidden="true" />Claude
      </LvButton>
    </Tip>
    <span class="item plain mode">{{ shell.state.mode }}</span>
  </footer>
</template>

<style scoped>
.status {
  display: flex;
  align-items: center;
  height: 26px;
  padding: 0 6px;
  background: var(--lovince-color-surface-raised);
  border-top: 1px solid var(--lovince-color-line);
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
}

.spacer {
  flex: 1;
}

.item {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 22px;
  padding: 0 8px;
  border: 0;
  border-radius: 4px;
  background: transparent;
  color: inherit;
  font: inherit;
  white-space: nowrap;
}

button.item {
  cursor: pointer;
}

button.item:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.glyph {
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
}

.count.error {
  color: var(--lovince-color-danger-ink);
}

.count.warning {
  color: var(--lovince-color-warning-ink);
}

.ready {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--lovince-color-success-ink);
}

.ready.off {
  background: var(--lovince-color-fg-subtle);
}

.mode {
  font-variant-numeric: tabular-nums;
}
</style>
