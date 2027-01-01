<script setup lang="ts">
import AppIcon from './AppIcon.vue'
import { LvIcon } from '@lovince/icons/vue'
import { act, claude, run, shell } from './state'

const shortcuts = [
  { keys: 'Ctrl Shift P', label: 'Search files and commands' },
  { keys: 'Ctrl P', label: 'Open a file' },
  { keys: 'Ctrl B', label: 'Show or hide files' },
  { keys: 'Space c w', label: 'Preview the app' },
  { keys: 'Alt C', label: 'Open or close Claude' },
] as const
</script>

<template>
  <section class="welcome" aria-label="Welcome">
    <div class="content">
      <h1>Darkmatter</h1>
      <p class="lead">Edit, run and preview your project.</p>

      <div class="columns">
        <div>
          <h2>Start</h2>
          <button type="button" class="link" @click="act('new_file')"><AppIcon name="newFile" :size="16" />New file</button>
          <button type="button" class="link" @click="run('File', 'Open Folder')"><LvIcon name="folder" :size="16" />Open folder…</button>
          <button type="button" class="link" @click="run('File', 'Open Project')"><LvIcon name="home" :size="16" />Open project…</button>
          <button type="button" class="link" @click="run('View', 'App Preview')"><AppIcon name="play" :size="16" />Preview this app</button>
          <button type="button" class="link" @click="claude('toggle')"><LvIcon name="spark" :size="16" />Ask Claude</button>

          <h2>Shortcuts</h2>
          <dl class="shortcuts">
            <template v-for="item in shortcuts" :key="item.keys">
              <dt>{{ item.label }}</dt>
              <dd><kbd>{{ item.keys }}</kbd></dd>
            </template>
          </dl>
        </div>

        <div>
          <h2>Recent</h2>
          <p v-if="!shell.state?.recent.length" class="empty">Projects you open appear here.</p>
          <button
            v-for="project in shell.state?.recent ?? []"
            :key="project.path"
            type="button"
            class="recent"
            @click="act('open_project', { path: project.path })"
          >
            <span class="recent-name">{{ project.name }}</span>
            <span class="recent-path">{{ project.path.replace(/^\/home\/[^/]+/, '~') }}</span>
          </button>
        </div>
      </div>
    </div>
  </section>
</template>

<style scoped>
.welcome {
  position: absolute;
  inset: 0;
  z-index: 2;
  overflow: auto;
  background: var(--lovince-color-surface);
  cursor: default;
}

.content {
  max-width: 760px;
  margin: 0 auto;
  padding: clamp(32px, 10vh, 96px) 40px 48px;
}

h1 {
  margin: 0;
  font-size: 32px;
  font-weight: 650;
  letter-spacing: -0.02em;
}

.lead {
  margin: 6px 0 40px;
  color: var(--lovince-color-fg-muted);
  font-size: 15px;
}

.columns {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
  gap: 48px;
}

@media (max-width: 720px) {
  .columns {
    grid-template-columns: 1fr;
    gap: 24px;
  }
}

h2 {
  margin: 0 0 10px;
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

h2:not(:first-child) {
  margin-top: 32px;
}

.link {
  display: flex;
  align-items: center;
  gap: 10px;
  width: 100%;
  height: 32px;
  padding: 0 8px;
  margin-left: -8px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-accent-ink);
  font: inherit;
  font-size: 14px;
  text-align: left;
  cursor: pointer;
}

.link:hover,
.recent:hover {
  background: var(--lovince-color-hover);
}

.shortcuts {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 8px 16px;
  margin: 0;
  font-size: 13px;
}

.shortcuts dt {
  color: var(--lovince-color-fg-muted);
}

.shortcuts dd {
  margin: 0;
}

kbd {
  padding: 2px 6px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 4px;
  background: var(--lovince-color-surface-raised);
  font: 11px var(--lovince-font-sans);
}

.empty {
  margin: 0;
  color: var(--lovince-color-fg-muted);
  font-size: 13px;
}

.recent {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 2px;
  width: 100%;
  padding: 8px;
  margin-left: -8px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: inherit;
  font: inherit;
  text-align: left;
  cursor: pointer;
}

.recent-name {
  color: var(--lovince-color-accent-ink);
  font-size: 14px;
}

.recent-path {
  max-width: 100%;
  overflow: hidden;
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  text-overflow: ellipsis;
  white-space: nowrap;
}
</style>
