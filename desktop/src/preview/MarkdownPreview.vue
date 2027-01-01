<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { openUrl } from '@tauri-apps/plugin-opener'
import 'katex/dist/katex.min.css'
import { computed, nextTick, ref, watch } from 'vue'
import { act, run } from '../shell/state'
import { guideLink, reading, search, sectionsOf } from './library'
import { renderMarkdown } from './markdown'
import type { Library, PreviewTheme } from './messages'
import { renderDiagrams } from './mermaid'

const props = defineProps<{
  readonly text: string
  readonly path: string
  readonly line: number
  readonly theme: PreviewTheme
  readonly guide?: boolean
  readonly library?: Library
}>()

const page = ref<HTMLElement>()
const sidebar = ref<HTMLElement>()
const article = ref<HTMLElement>()

interface Entry {
  readonly id: string
  readonly text: string
  readonly level: number
  readonly body: string
}

const outline = ref<readonly Entry[]>([])
const query = ref('')
const current = ref('')
const contents = ref(false)

const currentGuide = computed(() => props.library?.guides.find((guide) => guide.name === props.library?.current))

const groups = computed(() => {
  const found = new Map<string, NonNullable<typeof props.library>['guides'][number][]>()
  for (const guide of props.library?.guides ?? []) found.set(guide.group, [...(found.get(guide.group) ?? []), guide])
  return [...found]
})

const chapters = computed(() => (currentGuide.value ? sectionsOf(currentGuide.value.text) : []))

const results = computed(() => search(props.library?.guides ?? [], query.value))

const visit = (name: string, anchor = '') => {
  if (name === props.library?.current) {
    query.value = ''
    if (anchor) jump(anchor)
    else page.value?.scrollTo({ top: 0 })
    return
  }
  reading.pending = anchor
  query.value = ''
  contents.value = false
  reading.trail = [...reading.trail.slice(0, reading.step + 1), name]
  reading.step = reading.trail.length - 1
  void act('open_guide', { name })
}

const travel = (by: number) => {
  const next = reading.step + by
  const name = reading.trail[next]
  if (!name) return
  reading.step = next
  reading.pending = ''
  void act('open_guide', { name })
}

watch(current, async () => {
  await nextTick()
  sidebar.value?.querySelector('[aria-current="location"]')?.scrollIntoView({ block: 'nearest' })
})

watch(
  () => props.library?.current,
  (name) => {
    if (!name || reading.trail[reading.step] === name) return
    reading.trail = [...reading.trail.slice(0, reading.step + 1), name]
    reading.step = reading.trail.length - 1
  },
  { immediate: true },
)

const shown = computed(() => {
  const words = query.value.trim().toLowerCase()
  if (!words) return outline.value
  return outline.value.filter((entry) => entry.text.toLowerCase().includes(words) || entry.body.includes(words))
})

const readOutline = () => {
  const root = article.value
  if (!props.guide || !root) return void (outline.value = [])
  const entries: Entry[] = []
  let open: { id: string; text: string; level: number; body: string[] } | undefined
  const close = () => {
    if (open) entries.push({ id: open.id, text: open.text, level: open.level, body: open.body.join(' ').toLowerCase() })
  }
  for (const element of root.children) {
    const level = element.tagName === 'H2' ? 2 : element.tagName === 'H3' ? 3 : 0
    if (level && element.id) {
      close()
      open = { id: element.id, text: element.textContent?.trim() ?? '', level, body: [] }
    } else if (open) {
      open.body.push(element.textContent ?? '')
    }
  }
  close()
  outline.value = entries
}

const onScroll = () => {
  const scroller = page.value
  if (!scroller || !outline.value.length) return
  const top = scroller.getBoundingClientRect().top + 48
  let id = outline.value[0]?.id ?? ''
  for (const entry of outline.value) {
    const heading = article.value?.querySelector<HTMLElement>(`[id="${CSS.escape(entry.id)}"]`)
    if (!heading || heading.getBoundingClientRect().top > top) break
    id = entry.id
  }
  current.value = id
}

const jump = (id: string, instant = false) => {
  const heading = article.value?.querySelector<HTMLElement>(`[id="${CSS.escape(id)}"]`)
  heading?.scrollIntoView({ behavior: instant || reducedMotion() ? 'auto' : 'smooth', block: 'start' })
  current.value = id
  contents.value = false
}

const html = computed(() => renderMarkdown(props.text))

const entryButton = 'block w-full cursor-pointer rounded-md py-1 pr-2 text-left hover:bg-current/10'
const name = computed(() => props.path.split(/[\\/]/).pop() || 'Untitled')

const style = computed(() => ({
  '--preview-page': props.theme.page,
  '--preview-ink': props.theme.ink,
  '--preview-quiet': props.theme.quiet,
  '--preview-accent': props.theme.accent,
  '--preview-string': props.theme.string,
  '--preview-keyword': props.theme.keyword,
  '--preview-number': props.theme.number,
  '--preview-panel': props.theme.panel,
  '--preview-line': props.theme.line,
  colorScheme: props.theme.dark ? 'dark' : 'light',
}))

const reducedMotion = () =>
  props.theme.motion === 'off' || window.matchMedia('(prefers-reduced-motion: reduce)').matches

const follow = () => {
  const scroller = page.value
  const root = article.value
  if (!scroller || !root) return
  let target: HTMLElement | undefined
  for (const element of root.querySelectorAll<HTMLElement>('[data-line]')) {
    if (Number(element.dataset.line) > props.line) break
    target = element
  }
  const top = target ? target.offsetTop - scroller.clientHeight / 3 : 0
  scroller.scrollTo({ top: Math.max(0, top), behavior: reducedMotion() ? 'auto' : 'smooth' })
}

const refresh = async () => {
  await nextTick()
  if (article.value) await renderDiagrams(article.value, props.theme.dark)
  readOutline()
  if (reading.pending) {
    jump(reading.pending, true)
    reading.pending = ''
  } else {
    follow()
  }
  onScroll()
}

watch([html, () => props.theme.dark], refresh, { immediate: true })
watch(() => props.line, follow)

const onClick = (event: MouseEvent) => {
  const link = event.target instanceof Element ? event.target.closest('a') : null
  if (!link) return
  event.preventDefault()
  const href = link.getAttribute('href') ?? ''
  const target = guideLink(href)
  if (target && props.library?.guides.some((guide) => guide.name === target.name)) return visit(target.name, target.anchor)
  if (href.startsWith('#')) {
    const heading = article.value?.querySelector<HTMLElement>(`[id="${CSS.escape(decodeURIComponent(href.slice(1)))}"]`)
    heading?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth', block: 'start' })
    return
  }
  if (/^(https?:|mailto:)/i.test(href)) void openUrl(href)
}
</script>

<template>
  <aside class="@container flex min-w-0 cursor-auto select-text flex-col border-l border-(--preview-line) bg-(--preview-page) text-(--preview-ink)" :style="style" aria-label="Markdown preview">
    <header class="flex items-center justify-between gap-3 border-b border-(--preview-line) px-4 py-2 font-sans text-xs/[1.4] font-medium">
      <LvButton
        v-if="guide"
        class="-ml-2 flex-none cursor-pointer rounded-md px-2 py-0.5 hover:bg-current/14 @2xl:hidden"
        :aria-expanded="contents"
        @click="contents = !contents"
        >Contents</LvButton
      >
      <template v-if="library">
        <LvButton class="grid size-6 flex-none cursor-pointer place-items-center rounded-md text-[15px]/none hover:bg-current/14 disabled:cursor-default disabled:opacity-35 disabled:hover:bg-transparent" :disabled="reading.step <= 0" aria-label="Back" title="Back" @click="travel(-1)">‹</LvButton>
        <LvButton class="grid size-6 flex-none cursor-pointer place-items-center rounded-md text-[15px]/none hover:bg-current/14 disabled:cursor-default disabled:opacity-35 disabled:hover:bg-transparent" :disabled="reading.step >= reading.trail.length - 1" aria-label="Forward" title="Forward" @click="travel(1)">›</LvButton>
        <span class="flex-1 truncate" :title="path">Documentation · {{ currentGuide?.title ?? name }}</span>
      </template>
      <span v-else class="flex-1 truncate" :title="path">{{ name }}</span>
      <LvButton class="grid size-6 flex-none cursor-pointer place-items-center rounded-md text-[15px]/none hover:bg-current/14" title="Close the preview" aria-label="Close the preview" @click="run('View', 'Markdown Preview')">×</LvButton>
    </header>
    <div class="flex min-h-0 flex-1">
      <nav
        v-if="guide && (library || outline.length)"
        class="w-60 flex-none flex-col border-r border-(--preview-line) font-sans text-[13px]"
        :class="contents ? 'flex' : 'hidden @2xl:flex'"
        ref="sidebar"
        aria-label="Guide contents"
      >
        <div class="p-3">
          <input
            v-model="query"
            type="search"
            class="h-8 w-full rounded-md border border-(--preview-line) bg-transparent px-2.5 outline-none focus:border-(--preview-accent)"
            :placeholder="library ? 'Search all guides' : 'Search the guide'"
            :aria-label="library ? 'Search all guides' : 'Search the guide'"
            data-ui-keys
          />
        </div>
        <div v-if="library && query.trim()" class="flex-1 overflow-y-auto px-2 pb-4">
          <section v-for="found in results" :key="found.guide.name" class="mb-2">
            <LvButton :class="[entryButton, 'truncate pl-2 font-medium']" @click="visit(found.guide.name)">{{ found.guide.title }}</LvButton>
            <LvButton
              v-for="section in found.sections"
              :key="section.id"
              :class="[entryButton, 'pl-5 leading-snug text-(--preview-quiet)']"
              @click="visit(found.guide.name, section.id)"
              >{{ section.title }}</LvButton
            >
          </section>
          <p v-if="results.length === 0" class="px-2 py-1 text-(--preview-quiet)">No guide mentions “{{ query }}”.</p>
        </div>
        <div v-else-if="library" class="flex-1 overflow-y-auto px-2 pb-4">
          <section v-for="[group, guides] in groups" :key="group" class="mb-3">
            <h3 class="px-2 pt-1 pb-1.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-(--preview-quiet)">{{ group }}</h3>
            <template v-for="item in guides" :key="item.name">
              <LvButton
                :class="[entryButton, 'truncate pl-2', item.name === library.current ? 'font-semibold text-(--preview-accent)' : '']"
                :aria-current="item.name === library.current ? 'page' : undefined"
                @click="visit(item.name)"
                >{{ item.title }}</LvButton
              >
              <template v-if="item.name === library.current">
                <LvButton
                  v-for="chapter in chapters"
                  :key="chapter.id"
                  :class="[entryButton, chapter.level === 3 ? 'pl-8 leading-snug text-(--preview-quiet)' : 'truncate pl-5', { 'bg-current/10 text-(--preview-accent)': current === chapter.id }]"
                  :title="chapter.title"
                  :aria-current="current === chapter.id ? 'location' : undefined"
                  @click="jump(chapter.id)"
                  >{{ chapter.title }}</LvButton
                >
              </template>
            </template>
          </section>
        </div>
        <ol v-else class="flex-1 overflow-y-auto px-2 pb-4">
          <li v-for="entry in shown" :key="entry.id">
            <LvButton
              class="block w-full cursor-pointer rounded-md py-1 pr-2 text-left hover:bg-current/10"
              :class="[entry.level === 3 ? 'pl-5 leading-snug text-(--preview-quiet)' : 'truncate pl-2 font-medium', { 'bg-current/10 text-(--preview-accent)': current === entry.id }]"
              :title="entry.text"
              :aria-current="current === entry.id ? 'location' : undefined"
              @click="jump(entry.id)"
              >{{ entry.text }}</LvButton
            >
          </li>
          <li v-if="shown.length === 0" class="px-2 py-1 text-(--preview-quiet)">Nothing matches “{{ query }}”.</li>
        </ol>
      </nav>
      <div ref="page" class="min-w-0 flex-1 overflow-y-auto overscroll-contain" @scroll.passive="onScroll">
        <article ref="article" class="markdown mx-auto max-w-[72ch] px-7 pt-6 pb-24 font-sans text-[15px]/[1.65] wrap-anywhere" v-html="html" @click="onClick" />
      </div>
    </div>
  </aside>
</template>

<style>
.markdown :is(h1, h2, h3, h4, h5, h6) {
  margin: 1.6em 0 0.5em;
  line-height: 1.25;
  text-wrap: balance;
  scroll-margin-top: 16px;
}

.markdown h1 {
  font-size: 1.9em;
}

.markdown h2 {
  padding-bottom: 0.3em;
  border-bottom: 1px solid var(--preview-line);
  font-size: 1.45em;
}

.markdown h3 {
  font-size: 1.2em;
}

.markdown > :first-child {
  margin-top: 0;
}

.markdown :is(p, ul, ol, blockquote, table, pre, figure) {
  margin: 0 0 1em;
}

.markdown a {
  color: var(--preview-accent);
  text-underline-offset: 2px;
}

.markdown code {
  padding: 0.1em 0.35em;
  border-radius: 4px;
  background: var(--preview-panel);
  font: 0.9em/1.5 'JetBrainsMono Nerd Font', ui-monospace, monospace;
}

.markdown pre.code {
  overflow-x: auto;
  padding: 14px 16px;
  border: 1px solid var(--preview-line);
  border-radius: 8px;
  background: var(--preview-panel);
}

.markdown pre.code code {
  padding: 0;
  background: none;
}

.markdown blockquote {
  padding: 0 1em;
  border-left: 3px solid var(--preview-line);
  color: var(--preview-quiet);
}

.markdown table {
  display: block;
  overflow-x: auto;
  border-collapse: collapse;
  font-variant-numeric: tabular-nums;
}

.markdown :is(th, td) {
  padding: 6px 12px;
  border: 1px solid var(--preview-line);
  overflow-wrap: break-word;
}

.markdown th {
  background: var(--preview-panel);
  text-align: left;
}

.markdown img {
  max-width: 100%;
}

.markdown hr {
  border: 0;
  border-top: 1px solid var(--preview-line);
}

.markdown .diagram {
  display: flex;
  justify-content: center;
  overflow-x: auto;
}

.markdown .diagram svg {
  max-width: 100%;
  height: auto;
}

.markdown .mermaid-source {
  padding: 14px 16px;
  border: 1px dashed var(--preview-line);
  border-radius: 8px;
  color: var(--preview-quiet);
  white-space: pre-wrap;
}

.markdown .diagram-error {
  border-color: #e06c75;
}

.markdown .katex-display {
  overflow-x: auto;
  overflow-y: hidden;
}

.hljs-comment,
.hljs-quote {
  color: var(--preview-quiet);
  font-style: italic;
}

.hljs-keyword,
.hljs-selector-tag,
.hljs-built_in,
.hljs-meta {
  color: var(--preview-keyword);
}

.hljs-string,
.hljs-regexp,
.hljs-addition {
  color: var(--preview-string);
}

.hljs-number,
.hljs-literal,
.hljs-variable,
.hljs-attr {
  color: var(--preview-number);
}

.hljs-title,
.hljs-section,
.hljs-name,
.hljs-type {
  color: var(--preview-accent);
}
</style>
