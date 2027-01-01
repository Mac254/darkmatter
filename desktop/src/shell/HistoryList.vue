<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { computed, onMounted, watch } from 'vue'
import { git } from './git'
import { ago, history, layout, loadHistory, moreHistory, toggleHistory, type Line } from './history'
import { act, focusEditor } from './state'

const laneWidth = 12
const rowHeight = 26
const maxLanes = 8
const colors = ['var(--lovince-color-accent)', '#e0af68', '#9ece6a', '#f7768e', '#7dcfff', '#bb9af7', '#ff9e64', '#73daca']

const rows = computed(() => layout(history.commits))
const lanes = computed(() => Math.min(maxLanes, Math.max(1, ...rows.value.map((row) => row.width))))
const graphWidth = computed(() => lanes.value * laneWidth + 4)

const x = (lane: number) => Math.min(lane, maxLanes - 1) * laneWidth + laneWidth / 2 + 2
const colorOf = (lane: number) => colors[lane % colors.length]

const path = (line: Line) => {
  const middle = rowHeight / 2
  if (line.half === 'full') return `M${x(line.from)} 0V${rowHeight}`
  const [top, bottom] = line.half === 'top' ? [0, middle] : [middle, rowHeight]
  const from = x(line.from)
  const to = x(line.to)
  if (from === to) return `M${from} ${top}V${bottom}`
  const bend = (bottom - top) / 2
  return `M${from} ${top}C${from} ${top + bend} ${to} ${bottom - bend} ${to} ${bottom}`
}

const show = (hash: string) => {
  void act('show_commit', { hash })
  focusEditor()
}

const details = (hash: string, author: string, time: number, subject: string) =>
  `${subject}\n${author}, ${new Date(time * 1000).toLocaleString()}\n${hash.slice(0, 10)}`

watch(() => [git.status?.branch, git.status?.ahead, git.status?.behind, git.notice], () => void loadHistory())
onMounted(() => void loadHistory())
</script>

<template>
  <section class="group history">
    <header class="group-head">
      <LvButton class="toggle" :aria-expanded="history.open" @click="toggleHistory">
        <span class="chevron" :class="{ open: history.open }" aria-hidden="true">›</span>
        History <span v-if="history.commits.length" class="count">{{ history.commits.length }}</span>
      </LvButton>
    </header>
    <template v-if="history.open">
      <p v-if="!history.loading && history.commits.length === 0" class="empty-text">No commits yet.</p>
      <div
        v-for="row in rows"
        :key="row.commit.hash"
        class="commit-row"
        role="button"
        tabindex="0"
        :title="details(row.commit.hash, row.commit.author, row.commit.time, row.commit.subject)"
        @click="show(row.commit.hash)"
        @keydown.enter="show(row.commit.hash)"
      >
        <svg class="graph" :width="graphWidth" :height="rowHeight" aria-hidden="true">
          <path v-for="(line, index) in row.lines" :key="index" :d="path(line)" :stroke="colorOf(line.lane)" fill="none" stroke-width="1.5" />
          <circle :cx="x(row.lane)" :cy="rowHeight / 2" :r="row.commit.parents.length > 1 ? 3 : 3.5" :fill="row.commit.parents.length > 1 ? 'var(--lovince-color-surface-raised)' : colorOf(row.lane)" :stroke="colorOf(row.lane)" stroke-width="1.5" />
        </svg>
        <span class="subject">{{ row.commit.subject }}</span>
        <span v-for="name in row.commit.refs.slice(0, 2)" :key="name" class="ref" :class="{ remote: name.includes('/') }">{{ name }}</span>
        <span class="when">{{ ago(row.commit.time) }}</span>
      </div>
      <LvButton v-if="history.commits.length >= history.limit" class="more" @click="moreHistory">Show older commits</LvButton>
    </template>
  </section>
</template>

<style scoped>
.group-head {
  display: flex;
  align-items: center;
  height: 28px;
  padding: 0 8px 0 6px;
}

.toggle {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  padding: 2px 6px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  font: inherit;
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
  cursor: pointer;
}

.toggle:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.chevron {
  display: inline-block;
  width: 10px;
  transition: transform 0.15s;
}

.chevron.open {
  transform: rotate(90deg);
}

.count {
  margin-left: 4px;
  padding: 0 6px;
  border-radius: 999px;
  background: var(--lovince-color-surface-sunken);
  font-weight: 500;
  letter-spacing: 0;
}

.empty-text {
  margin: 0;
  padding: 8px 14px;
  color: var(--lovince-color-fg-muted);
}

.commit-row {
  display: flex;
  align-items: center;
  gap: 6px;
  height: 26px;
  padding: 0 10px 0 8px;
  cursor: pointer;
  outline: none;
}

.commit-row:hover,
.commit-row:focus-visible {
  background: var(--lovince-color-hover);
}

.graph {
  flex: none;
}

.subject {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.ref {
  flex: none;
  max-width: 90px;
  padding: 0 6px;
  overflow: hidden;
  border-radius: 999px;
  background: color-mix(in oklch, var(--lovince-color-accent) 22%, transparent);
  color: var(--lovince-color-fg);
  font-size: 11px;
  line-height: 18px;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.ref.remote {
  background: var(--lovince-color-surface-sunken);
  color: var(--lovince-color-fg-muted);
}

.when {
  flex: none;
  color: var(--lovince-color-fg-subtle);
  font-size: 11px;
  white-space: nowrap;
}

.more {
  display: block;
  margin: 6px auto 0;
  padding: 4px 10px;
  border: 1px solid var(--lovince-color-line-strong);
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
}

.more:hover {
  color: var(--lovince-color-fg);
}

@media (prefers-reduced-motion: reduce) {
  .chevron {
    transition: none;
  }
}
</style>
