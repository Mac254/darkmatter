<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import Tip from './Tip.vue'
import { LvIcon } from '@lovince/icons/vue'
import { startDrag } from './dock'
import { fileGlyph } from './glyphs'
import { act, focusEditor, shell, type Tab } from './state'

const open = (tab: Tab) => {
  void act('switch', { id: tab.id })
  focusEditor()
}

const close = (tab: Tab) => void act('close', { id: tab.id })

const shortPath = (tab: Tab) => {
  const root = shell.state?.root ?? ''
  if (root && tab.path.startsWith(`${root}/`)) return tab.path.slice(root.length + 1)
  return tab.path.replace(/^\/home\/[^/]+/, '~') || tab.label
}

const onAux = (event: MouseEvent, tab: Tab) => {
  if (event.button === 1) close(tab)
}
</script>

<template>
  <div class="tabs" role="tablist" data-tour="tabs" aria-label="Open files">
    <div
      v-for="tab in shell.state?.tabs ?? []"
      :key="tab.id"
      class="tab"
      :class="{ current: tab.current }"
      role="tab"
      :aria-selected="tab.current"
      tabindex="0"
      @click="open(tab)"
      @auxclick="onAux($event, tab)"
      @pointerdown="startDrag({ kind: 'tab', id: tab.id, label: tab.label }, $event)"
      @keydown.enter="open(tab)"
    >
      <span class="glyph" :style="{ color: fileGlyph({ name: tab.label, path: tab.path, folder: false }).color }" aria-hidden="true">
        {{ fileGlyph({ name: tab.label, path: tab.path, folder: false }).icon }}
      </span>
      <Tip :label="shortPath(tab)">
        <span class="label" :class="{ error: tab.errors > 0 }">{{ tab.label }}</span>
      </Tip>
      <Tip :label="tab.modified ? 'Unsaved changes. Close.' : 'Close'">
        <LvButton class="close" :class="{ modified: tab.modified }" :aria-label="`Close ${tab.label}`" @click.stop="close(tab)">
          <span class="dot" aria-hidden="true" />
          <LvIcon name="close" :size="12" />
        </LvButton>
      </Tip>
    </div>
  </div>
</template>

<style scoped>
.tabs {
  display: flex;
  height: 36px;
  overflow-x: auto;
  overflow-y: hidden;
  background: var(--lovince-color-surface-raised);
  border-bottom: 1px solid var(--lovince-color-line);
  scrollbar-width: none;
}

.tab {
  position: relative;
  display: flex;
  flex: none;
  align-items: center;
  gap: 6px;
  max-width: 220px;
  padding: 0 6px 0 12px;
  border-right: 1px solid var(--lovince-color-line);
  color: var(--lovince-color-fg-muted);
  font-size: 13px;
  cursor: pointer;
}

.tab:hover {
  color: var(--lovince-color-fg);
}

.tab.current {
  background: var(--lovince-color-surface);
  color: var(--lovince-color-fg);
}

.tab.current::after {
  content: '';
  position: absolute;
  left: 0;
  right: 0;
  bottom: -1px;
  height: 1px;
  background: var(--lovince-color-surface);
}

.tab.current::before {
  content: '';
  position: absolute;
  left: 0;
  right: 0;
  top: 0;
  height: 2px;
  background: var(--lovince-color-accent);
}

.glyph {
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
}

.label {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.label.error {
  color: var(--lovince-color-danger-ink);
}

.close {
  position: relative;
  display: grid;
  place-items: center;
  width: 20px;
  height: 20px;
  border: 0;
  border-radius: 4px;
  background: transparent;
  color: inherit;
  cursor: pointer;
  opacity: 0;
}

.tab:hover .close,
.tab.current .close,
.close:focus-visible {
  opacity: 1;
}

.close:hover {
  background: var(--lovince-color-hover);
}

.dot {
  display: none;
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: currentColor;
}

.close.modified {
  opacity: 1;
}

.close.modified .dot {
  display: block;
}

.close.modified :deep(svg) {
  display: none;
}

.close.modified:hover .dot {
  display: none;
}

.close.modified:hover :deep(svg) {
  display: block;
}
</style>
