<script setup lang="ts">
import Tip from './Tip.vue'
import { LvIcon } from '@lovince/icons/vue'
import { ref } from 'vue'
import FileTree from './FileTree.vue'
import { act, run, shell } from './state'

const tree = ref<InstanceType<typeof FileTree>>()
</script>

<template>
  <section class="explorer" aria-label="Explorer">
    <header class="explorer-head">
      <span class="title">{{ shell.state?.project ?? 'Files' }}</span>
      <Tip label="New file">
        <button type="button" class="head-button" aria-label="New file" @click="act('new_file')">
          <LvIcon name="plus" :size="15" />
        </button>
      </Tip>
      <Tip label="Refresh the file list">
        <button type="button" class="head-button" aria-label="Refresh the file list" @click="tree?.refresh()">
          <LvIcon name="restart" :size="14" />
        </button>
      </Tip>
    </header>
    <div class="explorer-body">
      <FileTree v-if="shell.state" ref="tree" :root="shell.state.root" />
    </div>
    <footer class="explorer-foot">
      <button type="button" class="foot-button" @click="run('File', 'Open Project')">Open another project…</button>
    </footer>
  </section>
</template>

<style scoped>
.explorer {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-width: 0;
  background: var(--lovince-color-surface-raised);
}

.explorer-head {
  display: flex;
  align-items: center;
  gap: 2px;
  height: 36px;
  padding: 0 6px 0 14px;
}

.title {
  flex: 1;
  overflow: hidden;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-overflow: ellipsis;
  text-transform: uppercase;
  white-space: nowrap;
}

.head-button {
  display: grid;
  place-items: center;
  width: 26px;
  height: 26px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  cursor: pointer;
}

.head-button:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.explorer-body {
  flex: 1;
  overflow: auto;
}

.explorer-foot {
  padding: 8px;
  border-top: 1px solid var(--lovince-color-line);
}

.foot-button {
  width: 100%;
  height: 28px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  font: inherit;
  font-size: 12px;
  text-align: left;
  padding: 0 8px;
  cursor: pointer;
}

.foot-button:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}
</style>
