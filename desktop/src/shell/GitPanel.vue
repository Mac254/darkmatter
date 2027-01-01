<script setup lang="ts">
import { iconButton, primaryButton, quietButton, sectionTitle, toneText } from './ui'
import { LvButton } from '@lovince/ui-vue/button'
import AppIcon from './AppIcon.vue'
import { LvIcon } from '@lovince/icons/vue'
import { computed, onMounted } from 'vue'
import Tip from './Tip.vue'
import HistoryList from './HistoryList.vue'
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

const rowButton = `grid size-[22px] place-items-center rounded-md ${quietButton}`
const syncButton = 'ml-auto h-6 cursor-pointer rounded-md border border-border-strong px-2.5 text-xs'
const file = 'max-w-[60%] flex-none truncate'
const gone = 'line-through text-muted-foreground'
</script>

<template>
  <section class="flex h-full min-w-0 flex-col bg-card text-[13px]" aria-label="Source control">
    <header class="flex h-9 items-center gap-0.5 pr-1.5 pl-3.5">
      <span :class="[sectionTitle, 'flex-1']">Source Control</span>
      <Tip label="Refresh">
        <LvButton :class="iconButton" aria-label="Refresh" @click="refreshGit()">
          <AppIcon name="refresh" :size="14" />
        </LvButton>
      </Tip>
      <Tip label="Pull new commits">
        <LvButton :class="iconButton" aria-label="Pull new commits" @click="sync('Pull')">
          <AppIcon name="pull" :size="14" />
        </LvButton>
      </Tip>
      <Tip label="Push your commits">
        <LvButton :class="iconButton" aria-label="Push your commits" @click="sync('Push')">
          <AppIcon name="push" :size="14" />
        </LvButton>
      </Tip>
    </header>

    <div v-if="git.status && !git.status.repository" class="px-3.5 py-4 text-muted-foreground">
      <p>This folder does not use Git yet.</p>
    </div>

    <template v-else-if="git.status">
      <div class="flex items-center gap-2 px-3 pb-2">
        <Tip label="Switch branch">
          <LvButton class="inline-flex min-w-0 cursor-pointer items-center gap-[5px] rounded-full bg-muted px-2 py-[3px] text-xs text-foreground hover:bg-hover" @click="run('Git', 'Switch Branch')">
            <span class="font-icons" aria-hidden="true">&#xe725;</span>{{ git.status.branch ?? 'No branch' }}
          </LvButton>
        </Tip>
        <span v-if="git.status.upstream && (git.status.ahead || git.status.behind)" class="flex gap-1.5 text-xs tabular-nums text-muted-foreground">
          <span v-if="git.status.behind" :title="`${git.status.behind} to pull`">↓{{ git.status.behind }}</span>
          <span v-if="git.status.ahead" :title="`${git.status.ahead} to push`">↑{{ git.status.ahead }}</span>
        </span>
        <LvButton v-if="git.status.ahead && git.status.upstream" :class="syncButton" @click="sync('Push')">Push</LvButton>
        <LvButton v-else-if="git.status.behind" :class="syncButton" @click="sync('Pull')">Pull</LvButton>
      </div>

      <div class="flex flex-col gap-2 border-b border-border px-3 pb-3">
        <textarea
          v-model="git.message"
          class="box-border min-h-[60px] w-full resize-y select-text rounded-md border border-border bg-background p-2 font-sans text-[13px]/[1.45] text-foreground outline-none focus:border-ring"
          rows="3"
          placeholder="What changed? (Ctrl+Enter to commit)"
          aria-label="Commit message"
          spellcheck="true"
          @keydown="onMessageKey"
          @input="git.error = ''"
        />
        <LvButton :class="[primaryButton, 'disabled:opacity-45 disabled:hover:bg-primary']" :disabled="!canCommit" @click="commit()">
          <AppIcon name="success" :size="14" />{{ git.busy ? 'Committing…' : commitLabel }}
        </LvButton>
        <p v-if="git.error" class="whitespace-pre-wrap rounded-md bg-[color-mix(in_oklch,var(--color-destructive-ink)_18%,var(--color-background))] px-2 py-1.5 text-xs wrap-anywhere" role="alert">{{ git.error }}</p>
        <p v-else-if="git.notice" class="whitespace-pre-wrap rounded-md px-2 py-1.5 text-xs wrap-anywhere text-muted-foreground" role="status">{{ git.notice }}</p>
      </div>

      <div class="flex-1 overflow-auto pt-1 pb-3">
        <p v-if="total === 0" class="px-3.5 py-4 text-muted-foreground">No changes. Everything is committed.</p>

        <section v-if="staged.length">
          <header class="flex h-7 items-center justify-between pr-2 pl-3.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-muted-foreground">
            <span>Staged <span class="ml-1 rounded-full bg-muted px-1.5 font-medium tracking-normal">{{ staged.length }}</span></span>
            <Tip label="Unstage all">
              <LvButton :class="rowButton" aria-label="Unstage all" @click="unstage(staged.map((change) => change.path))">
                <LvIcon name="minus" :size="13" />
              </LvButton>
            </Tip>
          </header>
          <div v-for="change in staged" :key="`s-${change.path}`" class="group flex h-6 cursor-pointer items-center gap-1.5 pr-2.5 pl-[22px] outline-none hover:bg-hover focus-visible:bg-hover" role="button" tabindex="0" @click="open(change, change.staged)" @keydown.enter="open(change, change.staged)">
            <span class="w-4 flex-none text-center font-icons" :style="{ color: fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).color }" aria-hidden="true">{{ fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).icon }}</span>
            <span :class="[file, { [gone]: change.staged === 'D' }]">{{ nameOf(change.path) }}</span>
            <span class="min-w-0 flex-1 truncate text-xs text-subtle-foreground">{{ folderOf(change.path) }}</span>
            <span class="hidden gap-0.5 group-hover:flex group-focus-within:flex">
              <Tip label="Open file"><LvButton :class="rowButton" aria-label="Open file" @click.stop="openFile(change)"><LvIcon name="file" :size="13" /></LvButton></Tip>
              <Tip label="Unstage"><LvButton :class="rowButton" aria-label="Unstage" @click.stop="unstage([change.path])"><LvIcon name="minus" :size="13" /></LvButton></Tip>
            </span>
            <Tip :label="kindOf(change.staged).label"><span class="w-3.5 flex-none text-center text-xs font-bold" :class="toneText(kindOf(change.staged).tone)">{{ kindOf(change.staged).short }}</span></Tip>
          </div>
        </section>

        <section v-if="unstaged.length">
          <header class="flex h-7 items-center justify-between pr-2 pl-3.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-muted-foreground">
            <span>Changes <span class="ml-1 rounded-full bg-muted px-1.5 font-medium tracking-normal">{{ unstaged.length }}</span></span>
            <Tip label="Stage all">
              <LvButton :class="rowButton" aria-label="Stage all" @click="stage(unstaged.map((change) => change.path))">
                <LvIcon name="plus" :size="13" />
              </LvButton>
            </Tip>
          </header>
          <div v-for="change in unstaged" :key="`u-${change.path}`" class="group flex h-6 cursor-pointer items-center gap-1.5 pr-2.5 pl-[22px] outline-none hover:bg-hover focus-visible:bg-hover" role="button" tabindex="0" @click="open(change, change.unstaged)" @keydown.enter="open(change, change.unstaged)">
            <span class="w-4 flex-none text-center font-icons" :style="{ color: fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).color }" aria-hidden="true">{{ fileGlyph({ name: nameOf(change.path), path: change.path, folder: false }).icon }}</span>
            <span :class="[file, { [gone]: change.unstaged === 'D' }]">{{ nameOf(change.path) }}</span>
            <span class="min-w-0 flex-1 truncate text-xs text-subtle-foreground">{{ folderOf(change.path) }}</span>
            <span class="hidden gap-0.5 group-hover:flex group-focus-within:flex">
              <Tip v-if="change.unstaged !== 'D'" label="Open file"><LvButton :class="rowButton" aria-label="Open file" @click.stop="openFile(change)"><LvIcon name="file" :size="13" /></LvButton></Tip>
              <Tip label="Stage"><LvButton :class="rowButton" aria-label="Stage" @click.stop="stage([change.path])"><LvIcon name="plus" :size="13" /></LvButton></Tip>
            </span>
            <Tip :label="kindOf(change.unstaged).label"><span class="w-3.5 flex-none text-center text-xs font-bold" :class="toneText(kindOf(change.unstaged).tone)">{{ kindOf(change.unstaged).short }}</span></Tip>
          </div>
        </section>

        <HistoryList />
      </div>
    </template>
  </section>
</template>
