<script setup lang="ts">
import AppIcon from './AppIcon.vue'
import { LvIcon } from '@lovince/icons/vue'
import { computed, onMounted } from 'vue'
import Tip from './Tip.vue'
import { commit, git, kindOf, later, refreshGit, stage, unstage, type Change } from './git'
import { fileGlyph } from './glyphs'
import { act, focusEditor, run, shell } from './state'

const staged = computed(() => git.status?.changes.filter((change) => change.staged !== null) ?? [])
const unstaged = computed(() => git.status?.changes.filter((change) => change.unstaged !== null) ?? [])
const total = computed(() => git.status?.changes.length ?? 0)
const commitLabel = computed(() => (staged.value.length > 0 ? `Commit ${staged.value.length}` : 'Commit All'))
const canCommit = computed(() => total.value > 0 && git.message.trim() !== '' && !git.busy)

const nameOf = (path: string) => path.slice(path.lastIndexOf('/') + 1)
const folderOf = (path: string) => (path.includes('/') ? path.slice(0, path.lastIndexOf('/')) : '')
const full = (path: string) => `${shell.state?.root ?? ''}/${path}`

const open = (change: Change, letter: string | null) => {
  if (letter === 'D') return
  const action = letter === '?' || letter === 'A' ? 'open_file' : 'show_changes'
  void act(action, { path: full(change.path) })
  focusEditor()
}

const openFile = (change: Change) => {
  void act('open_file', { path: full(change.path) })
  focusEditor()
}

const onMessageKey = (event: KeyboardEvent) => {
  if (event.key === 'Enter' && (event.ctrlKey || event.metaKey)) {
    event.preventDefault()
    void commit()
  }
}

const sync = (name: 'Pull' | 'Push') => {
  void run('Git', name)
  later()
}

onMounted(() => void refreshGit())
</script>

<template>
  <section class="git" aria-label="Source control">
    <header class="git-head">
      <span class="title">Source Control</span>
      <Tip label="Refresh">
        <button type="button" class="head-button" aria-label="Refresh" @click="refreshGit()">
          <AppIcon name="refresh" :size="14" />
        </button>
      </Tip>
      <Tip label="Pull new commits">
        <button type="button" class="head-button" aria-label="Pull new commits" @click="sync('Pull')">
          <AppIcon name="pull" :size="14" />
        </button>
      </Tip>
      <Tip label="Push your commits">
        <button type="button" class="head-button" aria-label="Push your commits" @click="sync('Push')">
          <AppIcon name="push" :size="14" />
        </button>
      </Tip>
    </header>

    <div v-if="git.status && !git.status.repository" class="empty">
      <p>This folder does not use Git yet.</p>
    </div>

    <template v-else-if="git.status">
      <div class="branch-row">
        <Tip label="Switch branch">
          <button type="button" class="branch" @click="run('Git', 'Switch Branch')">
            <span class="glyph" aria-hidden="true">&#xe725;</span>{{ git.status.branch ?? 'No branch' }}
          </button>
        </Tip>
        <span v-if="git.status.upstream && (git.status.ahead || git.status.behind)" class="sync-count">
          <span v-if="git.status.behind" :title="`${git.status.behind} to pull`">↓{{ git.status.behind }}</span>
          <span v-if="git.status.ahead" :title="`${git.status.ahead} to push`">↑{{ git.status.ahead }}</span>
        </span>
        <button v-if="git.status.ahead && git.status.upstream" type="button" class="sync" @click="sync('Push')">Push</button>
        <button v-else-if="git.status.behind" type="button" class="sync" @click="sync('Pull')">Pull</button>
      </div>

      <div class="compose">
        <textarea
          v-model="git.message"
          class="message"
          rows="3"
          placeholder="What changed? (Ctrl+Enter to commit)"
          aria-label="Commit message"
          spellcheck="true"
          @keydown="onMessageKey"
          @input="git.error = ''"
        />
        <button type="button" class="commit" :disabled="!canCommit" @click="commit()">
          <AppIcon name="success" :size="14" />{{ git.busy ? 'Committing…' : commitLabel }}
        </button>
        <p v-if="git.error" class="error-text" role="alert">{{ git.error }}</p>
        <p v-else-if="git.notice" class="notice" role="status">{{ git.notice }}</p>
      </div>

      <div class="lists">
        <p v-if="total === 0" class="empty-text">No changes. Everything is committed.</p>

        <section v-if="staged.length" class="group">
          <header class="group-head">
            <span>Staged <span class="count">{{ staged.length }}</span></span>
            <Tip label="Unstage all">
              <button type="button" class="row-button" aria-label="Unstage all" @click="unstage(staged.map((change) => change.path))">
                <LvIcon name="minus" :size="13" />
              </button>
            </Tip>
          </header>
          <div v-for="change in staged" :key="`s-${change.path}`" class="change" role="button" tabindex="0" @click="open(change, change.staged)" @keydown.enter="open(change, change.staged)">
            <span class="glyph" :style="{ color: fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).color }" aria-hidden="true">{{ fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).icon }}</span>
            <span class="file" :class="{ gone: change.staged === 'D' }">{{ nameOf(change.path) }}</span>
            <span class="folder">{{ folderOf(change.path) }}</span>
            <span class="actions">
              <Tip label="Open file"><button type="button" class="row-button" aria-label="Open file" @click.stop="openFile(change)"><LvIcon name="file" :size="13" /></button></Tip>
              <Tip label="Unstage"><button type="button" class="row-button" aria-label="Unstage" @click.stop="unstage([change.path])"><LvIcon name="minus" :size="13" /></button></Tip>
            </span>
            <Tip :label="kindOf(change.staged).label"><span class="letter" :class="kindOf(change.staged).tone">{{ kindOf(change.staged).short }}</span></Tip>
          </div>
        </section>

        <section v-if="unstaged.length" class="group">
          <header class="group-head">
            <span>Changes <span class="count">{{ unstaged.length }}</span></span>
            <Tip label="Stage all">
              <button type="button" class="row-button" aria-label="Stage all" @click="stage(unstaged.map((change) => change.path))">
                <LvIcon name="plus" :size="13" />
              </button>
            </Tip>
          </header>
          <div v-for="change in unstaged" :key="`u-${change.path}`" class="change" role="button" tabindex="0" @click="open(change, change.unstaged)" @keydown.enter="open(change, change.unstaged)">
            <span class="glyph" :style="{ color: fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).color }" aria-hidden="true">{{ fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).icon }}</span>
            <span class="file" :class="{ gone: change.unstaged === 'D' }">{{ nameOf(change.path) }}</span>
            <span class="folder">{{ folderOf(change.path) }}</span>
            <span class="actions">
              <Tip v-if="change.unstaged !== 'D'" label="Open file"><button type="button" class="row-button" aria-label="Open file" @click.stop="openFile(change)"><LvIcon name="file" :size="13" /></button></Tip>
              <Tip label="Stage"><button type="button" class="row-button" aria-label="Stage" @click.stop="stage([change.path])"><LvIcon name="plus" :size="13" /></button></Tip>
            </span>
            <Tip :label="kindOf(change.unstaged).label"><span class="letter" :class="kindOf(change.unstaged).tone">{{ kindOf(change.unstaged).short }}</span></Tip>
          </div>
        </section>
      </div>
    </template>
  </section>
</template>

<style scoped>
.git {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-width: 0;
  background: var(--lovince-color-surface-raised);
  font-size: 13px;
}

.git-head {
  display: flex;
  align-items: center;
  gap: 2px;
  height: 36px;
  padding: 0 6px 0 14px;
}

.title {
  flex: 1;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.head-button,
.row-button {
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

.row-button {
  width: 22px;
  height: 22px;
}

.head-button:hover,
.row-button:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.branch-row {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 0 12px 8px;
}

.branch {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  min-width: 0;
  padding: 3px 8px;
  border: 0;
  border-radius: 999px;
  background: var(--lovince-color-surface-sunken);
  color: var(--lovince-color-fg);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
}

.branch:hover {
  background: var(--lovince-color-hover);
}

.sync-count {
  display: flex;
  gap: 6px;
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
  font-variant-numeric: tabular-nums;
}

.sync {
  margin-left: auto;
  height: 24px;
  padding: 0 10px;
  border: 1px solid var(--lovince-color-line-strong);
  border-radius: 6px;
  background: transparent;
  color: inherit;
  font: inherit;
  font-size: 12px;
  cursor: pointer;
}

.compose {
  display: flex;
  flex-direction: column;
  gap: 8px;
  padding: 0 12px 12px;
  border-bottom: 1px solid var(--lovince-color-line);
}

.message {
  box-sizing: border-box;
  width: 100%;
  min-height: 60px;
  padding: 8px;
  border: 1px solid var(--lovince-color-line);
  border-radius: 6px;
  background: var(--lovince-color-surface);
  color: var(--lovince-color-fg);
  font: 13px/1.45 var(--lovince-font-sans);
  resize: vertical;
  outline: none;
  user-select: text;
}

.message:focus {
  border-color: var(--lovince-color-focus-ring);
}

.commit {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  height: 30px;
  border: 0;
  border-radius: 6px;
  background: var(--lovince-color-accent);
  color: var(--lovince-color-fg-on-accent);
  font: inherit;
  font-weight: 600;
  cursor: pointer;
}

.commit:hover:not(:disabled) {
  background: var(--lovince-color-accent-hover);
}

.commit:disabled {
  opacity: 0.45;
  cursor: default;
}

.error-text,
.notice {
  margin: 0;
  padding: 6px 8px;
  border-radius: 6px;
  font-size: 12px;
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}

.error-text {
  background: color-mix(in oklch, var(--lovince-color-danger-ink) 18%, var(--lovince-color-surface));
}

.notice {
  color: var(--lovince-color-fg-muted);
}

.lists {
  flex: 1;
  overflow: auto;
  padding: 4px 0 12px;
}

.empty,
.empty-text {
  margin: 0;
  padding: 16px 14px;
  color: var(--lovince-color-fg-muted);
}

.group-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  height: 28px;
  padding: 0 8px 0 14px;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.count {
  margin-left: 4px;
  padding: 0 6px;
  border-radius: 999px;
  background: var(--lovince-color-surface-sunken);
  font-weight: 500;
  letter-spacing: 0;
}

.change {
  display: flex;
  align-items: center;
  gap: 6px;
  height: 24px;
  padding: 0 10px 0 22px;
  cursor: pointer;
  outline: none;
}

.change:hover,
.change:focus-visible {
  background: var(--lovince-color-hover);
}

.glyph {
  width: 16px;
  flex: none;
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
  text-align: center;
}

.file {
  flex: none;
  max-width: 60%;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.file.gone {
  text-decoration: line-through;
  color: var(--lovince-color-fg-muted);
}

.folder {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  color: var(--lovince-color-fg-subtle);
  font-size: 12px;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.actions {
  display: none;
  gap: 2px;
}

.change:hover .actions,
.change:focus-within .actions {
  display: flex;
}

.letter {
  width: 14px;
  flex: none;
  font-size: 12px;
  font-weight: 700;
  text-align: center;
}

.letter.warning {
  color: var(--lovince-color-warning-ink);
}

.letter.success {
  color: var(--lovince-color-success-ink);
}

.letter.danger {
  color: var(--lovince-color-danger-ink);
}

.letter.accent {
  color: var(--lovince-color-accent-ink);
}

.letter.muted {
  color: var(--lovince-color-fg-muted);
}
</style>
