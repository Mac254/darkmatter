<script setup lang="ts">
import { quietButton } from './ui'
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
  <section>
    <header class="flex h-7 items-center pr-2 pl-1.5">
      <LvButton :class="[quietButton, 'inline-flex items-center gap-1 rounded-md px-1.5 py-0.5 text-[11px] font-semibold uppercase tracking-[0.06em]']" :aria-expanded="history.open" @click="toggleHistory">
        <span class="inline-block w-2.5 transition-transform motion-reduce:transition-none" :class="{ 'rotate-90': history.open }" aria-hidden="true">›</span>
        History <span v-if="history.commits.length" class="ml-1 rounded-full bg-muted px-1.5 font-medium tracking-normal">{{ history.commits.length }}</span>
      </LvButton>
    </header>
    <template v-if="history.open">
      <p v-if="!history.loading && history.commits.length === 0" class="px-3.5 py-2 text-muted-foreground">No commits yet.</p>
      <div
        v-for="row in rows"
        :key="row.commit.hash"
        class="flex h-[26px] cursor-pointer items-center gap-1.5 pr-2.5 pl-2 outline-none hover:bg-hover focus-visible:bg-hover"
        role="button"
        tabindex="0"
        :title="details(row.commit.hash, row.commit.author, row.commit.time, row.commit.subject)"
        @click="show(row.commit.hash)"
        @keydown.enter="show(row.commit.hash)"
      >
        <svg class="flex-none" :width="graphWidth" :height="rowHeight" aria-hidden="true">
          <path v-for="(line, index) in row.lines" :key="index" :d="path(line)" :stroke="colorOf(line.lane)" fill="none" stroke-width="1.5" />
          <circle :cx="x(row.lane)" :cy="rowHeight / 2" :r="row.commit.parents.length > 1 ? 3 : 3.5" :fill="row.commit.parents.length > 1 ? 'var(--color-card)' : colorOf(row.lane)" :stroke="colorOf(row.lane)" stroke-width="1.5" />
        </svg>
        <span class="min-w-0 flex-1 truncate">{{ row.commit.subject }}</span>
        <span v-for="name in row.commit.refs.slice(0, 2)" :key="name" class="max-w-[90px] flex-none truncate rounded-full px-1.5 text-[11px]/[18px]" :class="name.includes('/') ? 'bg-muted text-muted-foreground' : 'bg-primary/22 text-foreground'">{{ name }}</span>
        <span class="flex-none whitespace-nowrap text-[11px] text-subtle-foreground">{{ ago(row.commit.time) }}</span>
      </div>
      <LvButton v-if="history.commits.length >= history.limit" class="mx-auto mt-1.5 block cursor-pointer rounded-md border border-border-strong px-2.5 py-1 text-xs text-muted-foreground hover:text-foreground" @click="moreHistory">Show older commits</LvButton>
    </template>
  </section>
</template>
