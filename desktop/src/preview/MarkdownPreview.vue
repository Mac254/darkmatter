<script setup lang="ts">
import { openUrl } from '@tauri-apps/plugin-opener'
import 'katex/dist/katex.min.css'
import { computed, nextTick, ref, watch } from 'vue'
import { run } from '../shell/state'
import { renderMarkdown } from './markdown'
import type { PreviewTheme } from './messages'
import { renderDiagrams } from './mermaid'

const props = defineProps<{
  readonly text: string
  readonly path: string
  readonly line: number
  readonly theme: PreviewTheme
}>()

const page = ref<HTMLElement>()
const article = ref<HTMLElement>()

const html = computed(() => renderMarkdown(props.text))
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
  follow()
}

watch([html, () => props.theme.dark], refresh, { immediate: true })
watch(() => props.line, follow)

const onClick = (event: MouseEvent) => {
  const link = event.target instanceof Element ? event.target.closest('a') : null
  if (!link) return
  event.preventDefault()
  const href = link.getAttribute('href') ?? ''
  if (href.startsWith('#')) {
    const heading = article.value?.querySelector<HTMLElement>(`[id="${CSS.escape(decodeURIComponent(href.slice(1)))}"]`)
    heading?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth', block: 'start' })
    return
  }
  if (/^(https?:|mailto:)/i.test(href)) void openUrl(href)
}
</script>

<template>
  <aside class="preview" :style="style" aria-label="Markdown preview">
    <header class="preview-bar">
      <span class="preview-name" :title="path">{{ name }}</span>
      <span class="preview-hint">Space c p closes</span>
      <button type="button" class="preview-close" title="Close the preview (Space c p)" aria-label="Close the preview" @click="run('View', 'Markdown Preview')">×</button>
    </header>
    <div ref="page" class="preview-page">
      <article ref="article" class="markdown" v-html="html" @click="onClick" />
    </div>
  </aside>
</template>

<style>
.preview {
  display: flex;
  flex-direction: column;
  min-width: 0;
  background: var(--preview-page);
  color: var(--preview-ink);
  border-left: 1px solid var(--preview-line);
  cursor: auto;
  user-select: text;
}

.preview-bar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 8px 16px;
  border-bottom: 1px solid var(--preview-line);
  font: 500 12px/1.4 system-ui, sans-serif;
}

.preview-name {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.preview-hint {
  flex: none;
  color: var(--preview-quiet);
}

.preview-page {
  flex: 1;
  overflow-y: auto;
  overscroll-behavior: contain;
}

.markdown {
  max-width: 72ch;
  margin: 0 auto;
  padding: 24px 28px 96px;
  font: 15px/1.65 system-ui, -apple-system, 'Segoe UI', sans-serif;
  overflow-wrap: anywhere;
}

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
.preview-close {
  display: grid;
  place-items: center;
  width: 24px;
  height: 24px;
  margin-left: 6px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: inherit;
  font: 15px/1 system-ui, sans-serif;
  cursor: pointer;
}

.preview-close:hover {
  background: color-mix(in oklch, currentColor 14%, transparent);
}
</style>
