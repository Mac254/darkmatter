<script setup lang="ts">
import { iconButton, quietButton, sectionTitle } from './ui'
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
  <section class="flex h-full min-w-0 flex-col bg-card" aria-label="Explorer">
    <header class="flex h-9 items-center gap-0.5 pr-1.5 pl-3.5">
      <span :class="[sectionTitle, 'flex-1']">{{ shell.state?.project ?? 'Files' }}</span>
      <Tip label="New file">
        <LvButton :class="iconButton" aria-label="New file" @click="startCreate('file')">
          <AppIcon name="newFile" :size="15" />
        </LvButton>
      </Tip>
      <Tip label="New folder">
        <LvButton :class="iconButton" aria-label="New folder" @click="startCreate('folder')">
          <AppIcon name="newFolder" :size="15" />
        </LvButton>
      </Tip>
      <Tip label="Refresh the file list">
        <LvButton :class="iconButton" aria-label="Refresh the file list" @click="refresh()">
          <AppIcon name="refresh" :size="14" />
        </LvButton>
      </Tip>
      <Tip label="Collapse all folders">
        <LvButton :class="iconButton" aria-label="Collapse all folders" @click="collapseAll()">
          <AppIcon name="collapse" :size="14" />
        </LvButton>
      </Tip>
    </header>
    <div class="flex-1 overflow-auto">
      <FileTree v-if="shell.state" :root="shell.state.root" />
    </div>
    <p v-if="files.notice" class="border-t border-border px-3.5 py-1.5 text-xs wrap-anywhere text-muted-foreground" role="status">{{ files.notice }}</p>
    <footer class="border-t border-border p-2">
      <LvButton :class="[quietButton, 'h-7 w-full rounded-md px-2 text-left text-xs']" @click="run('File', 'Open Project')">Open another project…</LvButton>
    </footer>
    <BinDialog />
  </section>
</template>
