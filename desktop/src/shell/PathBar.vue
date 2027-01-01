<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { computed } from 'vue'
import Tip from './Tip.vue'
import { reveal } from './files'
import { fileGlyph } from './glyphs'
import { act, focusEditor, shell } from './state'

interface Crumb {
  readonly name: string
  readonly path: string
}

const crumbs = computed<readonly Crumb[]>(() => {
  const state = shell.state
  if (!state || !state.file.editing || !state.file.path.startsWith(`${state.root}/`)) return []
  const parts = state.file.path.slice(state.root.length + 1).split('/')
  return parts.map((name, index) => ({ name, path: `${state.root}/${parts.slice(0, index + 1).join('/')}` }))
})

const go = (direction: 'back' | 'forward') => {
  void act(direction)
  focusEditor()
}
</script>

<template>
  <nav v-if="shell.state && !shell.state.welcome" class="pathbar" aria-label="File path">
    <Tip label="Go back" keys="Alt ←">
      <LvButton class="nav" aria-label="Go back" @click="go('back')">‹</LvButton>
    </Tip>
    <Tip label="Go forward" keys="Alt →">
      <LvButton class="nav" aria-label="Go forward" @click="go('forward')">›</LvButton>
    </Tip>
    <ol class="crumbs">
      <li class="crumb root">
        <Tip label="Show in the file list">
          <LvButton class="crumb-button" @click="reveal(crumbs[0]?.path ?? '')">{{ shell.state.project }}</LvButton>
        </Tip>
      </li>
      <li v-for="(crumb, index) in crumbs" :key="crumb.path" class="crumb">
        <span class="sep" aria-hidden="true">›</span>
        <Tip label="Show in the file list">
          <LvButton class="crumb-button" :class="{ last: index === crumbs.length - 1 }" @click="reveal(crumb.path)">
            <span
              v-if="index === crumbs.length - 1"
              class="glyph"
              :style="{ color: fileGlyph({ name: crumb.name, path: crumb.path, folder: false }).color }"
              aria-hidden="true"
              >{{ fileGlyph({ name: crumb.name, path: crumb.path, folder: false }).icon }}</span
            >{{ crumb.name }}
          </LvButton>
        </Tip>
      </li>
    </ol>
  </nav>
</template>

<style scoped>
.pathbar {
  display: flex;
  align-items: center;
  gap: 2px;
  height: 26px;
  padding: 0 8px 0 4px;
  background: var(--lovince-color-surface);
  border-bottom: 1px solid color-mix(in oklch, var(--lovince-color-line) 60%, transparent);
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
}

.nav {
  display: grid;
  place-items: center;
  width: 22px;
  height: 22px;
  border: 0;
  border-radius: 4px;
  background: transparent;
  color: inherit;
  font-size: 16px;
  line-height: 1;
  cursor: pointer;
}

.nav:hover,
.crumb-button:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.crumbs {
  display: flex;
  align-items: center;
  min-width: 0;
  margin: 0 0 0 6px;
  padding: 0;
  overflow: hidden;
  list-style: none;
  white-space: nowrap;
}

.crumb {
  display: flex;
  align-items: center;
  min-width: 0;
}

.sep {
  padding: 0 2px;
  color: var(--lovince-color-fg-subtle);
}

.crumb-button {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  max-width: 220px;
  height: 20px;
  padding: 0 4px;
  overflow: hidden;
  border: 0;
  border-radius: 4px;
  background: transparent;
  color: inherit;
  font: inherit;
  text-overflow: ellipsis;
  cursor: pointer;
}

.crumb-button.last {
  color: var(--lovince-color-fg);
}

.glyph {
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
}
</style>
