<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import AppIcon from './AppIcon.vue'
import Tip from './Tip.vue'
import { onMounted, onUnmounted } from 'vue'
import BinDialog from './BinDialog.vue'
import FileTree from './FileTree.vue'
import { collapseAll, files, refresh, startCreate } from './files'
import { run, shell } from './state'

onMounted(() => window.addEventListener('focus', refresh))
onUnmounted(() => window.removeEventListener('focus', refresh))
</script>

<template>
  <section class="explorer" aria-label="Explorer">
    <header class="explorer-head">
      <span class="title">{{ shell.state?.project ?? 'Files' }}</span>
      <Tip label="New file">
        <LvButton class="head-button" aria-label="New file" @click="startCreate('file')">
          <AppIcon name="newFile" :size="15" />
        </LvButton>
      </Tip>
      <Tip label="New folder">
        <LvButton class="head-button" aria-label="New folder" @click="startCreate('folder')">
          <AppIcon name="newFolder" :size="15" />
        </LvButton>
      </Tip>
      <Tip label="Refresh the file list">
        <LvButton class="head-button" aria-label="Refresh the file list" @click="refresh()">
          <AppIcon name="refresh" :size="14" />
        </LvButton>
      </Tip>
      <Tip label="Collapse all folders">
        <LvButton class="head-button" aria-label="Collapse all folders" @click="collapseAll()">
          <AppIcon name="collapse" :size="14" />
        </LvButton>
      </Tip>
    </header>
    <div class="explorer-body">
      <FileTree v-if="shell.state" :root="shell.state.root" />
    </div>
    <p v-if="files.notice" class="notice" role="status">{{ files.notice }}</p>
    <footer class="explorer-foot">
      <LvButton class="foot-button" @click="run('File', 'Open Project')">Open another project…</LvButton>
    </footer>
    <BinDialog />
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

.notice {
  margin: 0;
  padding: 6px 14px;
  border-top: 1px solid var(--lovince-color-line);
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  overflow-wrap: anywhere;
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
