<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { computed, onMounted } from 'vue'
import AppIcon from './AppIcon.vue'
import Tip from './Tip.vue'
import { applyExtensions, extensions, loadExtensions, setExtension, type Extension } from './extensions'

const matches = (item: Extension) => {
  const query = extensions.query.trim().toLowerCase()
  return !query || `${item.name} ${item.category} ${item.about}`.toLowerCase().includes(query)
}

const shown = computed(() => extensions.items.filter(matches))
const installed = computed(() => shown.value.filter((item) => item.installed))
const groups = computed(() => {
  const found = new Map<string, Extension[]>()
  for (const item of shown.value) {
    if (item.installed) continue
    found.set(item.category, [...(found.get(item.category) ?? []), item])
  }
  return [...found.entries()]
})

const selected = computed(() => extensions.items.find((item) => item.id === extensions.selected) ?? null)

const choose = (item: Extension) => {
  extensions.selected = item.id
}

onMounted(() => void loadExtensions())
</script>

<template>
  <section class="extensions" aria-label="Extensions">
    <header class="head">
      <span class="title">Extensions</span>
      <Tip label="Refresh">
        <LvButton class="head-button" aria-label="Refresh" @click="loadExtensions()">
          <AppIcon name="refresh" :size="14" />
        </LvButton>
      </Tip>
    </header>

    <div class="search">
      <AppIcon name="search" :size="13" />
      <input v-model="extensions.query" type="search" placeholder="Search extensions" aria-label="Search extensions" data-ui-keys />
    </div>

    <div v-if="extensions.changed" class="apply" role="status">
      <span>Changes take effect after they are applied.</span>
      <LvButton class="apply-button" @click="applyExtensions()">Apply now</LvButton>
    </div>

    <div v-if="selected" class="details" aria-live="polite">
      <LvButton class="back" @click="extensions.selected = null">‹ All extensions</LvButton>
      <div class="details-head">
        <span class="big-glyph" :style="{ color: selected.color ?? undefined }" aria-hidden="true">{{ selected.icon }}</span>
        <div class="text">
          <h2 class="details-name">{{ selected.name }}</h2>
          <span class="about">{{ selected.category }} · {{ selected.installed ? 'Installed' : 'Not installed' }}</span>
        </div>
      </div>
      <LvButton v-if="selected.installed" class="action remove wide" @click="setExtension(selected.id, false)">Remove</LvButton>
      <LvButton v-else class="action wide" @click="setExtension(selected.id, true)">Install</LvButton>
      <p class="details-about">{{ selected.about }}.</p>
      <dl class="facts">
        <template v-if="selected.types.length">
          <dt>Turns on for</dt>
          <dd>{{ selected.types.map((type) => `.${type}`).join(', ') }} files, and asks to install when you open one</dd>
        </template>
        <template v-if="selected.needs">
          <dt>Needs</dt>
          <dd>{{ selected.needs }}</dd>
        </template>
        <template v-if="selected.included">
          <dt>Comes with Darkmatter</dt>
          <dd>Installed from the start. You can remove it.</dd>
        </template>
        <dt>After changes</dt>
        <dd>Press Apply now to download and set it up. It works in Neovim, not VS Code.</dd>
      </dl>
    </div>

    <div v-else class="list">
      <p v-if="extensions.loaded && shown.length === 0" class="empty">No extension matches “{{ extensions.query }}”.</p>

      <template v-if="installed.length">
        <h3 class="section">Installed <span class="count">{{ installed.length }}</span></h3>
        <div v-for="item in installed" :key="item.id" class="item" role="button" tabindex="0" :aria-label="`${item.name} details`" @click="choose(item)" @keydown.enter.self="choose(item)">
          <span class="glyph" :style="{ color: item.color ?? undefined }" aria-hidden="true">{{ item.icon }}</span>
          <div class="text">
            <span class="name">{{ item.name }}</span>
            <span class="about">{{ item.about }}</span>
          </div>
          <LvButton class="action remove" :aria-label="`Remove ${item.name}`" @click.stop="setExtension(item.id, false)">Remove</LvButton>
        </div>
      </template>

      <template v-for="[category, items] in groups" :key="category">
        <h3 class="section">{{ category }} <span class="count">{{ items.length }}</span></h3>
        <div v-for="item in items" :key="item.id" class="item" role="button" tabindex="0" :aria-label="`${item.name} details`" @click="choose(item)" @keydown.enter.self="choose(item)">
          <span class="glyph" :style="{ color: item.color ?? undefined }" aria-hidden="true">{{ item.icon }}</span>
          <div class="text">
            <span class="name">{{ item.name }}</span>
            <span class="about">{{ item.about }}</span>
          </div>
          <LvButton class="action" :aria-label="`Install ${item.name}`" @click.stop="setExtension(item.id, true)">Install</LvButton>
        </div>
      </template>
    </div>
  </section>
</template>

<style scoped>
.extensions {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-width: 0;
  background: var(--lovince-color-surface-raised);
  font-size: 13px;
}

.head {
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

.search {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 0 12px 10px;
  padding: 0 8px;
  border: 1px solid var(--lovince-color-line-strong);
  border-radius: 6px;
  background: var(--lovince-color-surface-sunken);
  color: var(--lovince-color-fg-muted);
}

.search:focus-within {
  border-color: var(--lovince-color-focus-ring);
}

.search input {
  flex: 1;
  min-width: 0;
  height: 28px;
  border: 0;
  outline: none;
  background: transparent;
  color: var(--lovince-color-fg);
  font: inherit;
}

.apply {
  display: flex;
  align-items: center;
  gap: 8px;
  margin: 0 12px 10px;
  padding: 8px 10px;
  border-radius: 6px;
  background: var(--lovince-color-accent-subtle);
  font-size: 12px;
}

.apply span {
  flex: 1;
}

.apply-button,
.action {
  flex: none;
  height: 24px;
  padding: 0 10px;
  border: 0;
  border-radius: 6px;
  background: var(--lovince-color-accent);
  color: var(--lovince-color-fg-on-accent);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
}

.apply-button:hover,
.action:hover {
  background: var(--lovince-color-accent-hover);
}

.list {
  flex: 1;
  overflow-y: auto;
  padding-bottom: 12px;
}

.section {
  margin: 10px 0 4px;
  padding: 0 14px;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.count {
  margin-left: 4px;
  font-weight: 500;
}

.item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 6px 12px 6px 14px;
}

.item:hover {
  background: var(--lovince-color-hover);
}

.glyph {
  flex: none;
  width: 18px;
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
  font-size: 16px;
  text-align: center;
}

.text {
  display: flex;
  flex: 1;
  flex-direction: column;
  min-width: 0;
}

.name,
.about {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.name {
  color: var(--lovince-color-fg);
}

.about {
  color: var(--lovince-color-fg-muted);
  font-size: 12px;
}

.action.remove {
  border: 1px solid var(--lovince-color-line-strong);
  background: transparent;
  color: var(--lovince-color-fg);
}

.action.remove:hover {
  background: var(--lovince-color-hover);
}

.empty {
  padding: 8px 14px;
  color: var(--lovince-color-fg-muted);
}
.item {
  cursor: pointer;
}

.item:hover,
.item:focus-visible {
  background: var(--lovince-color-hover);
  outline: none;
}

.details {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 12px;
  padding: 4px 14px 16px;
  overflow: auto;
}

.back {
  align-self: flex-start;
  padding: 3px 6px;
  margin-left: -6px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--lovince-color-fg-muted);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
}

.back:hover {
  background: var(--lovince-color-hover);
  color: var(--lovince-color-fg);
}

.details-head {
  display: flex;
  align-items: center;
  gap: 12px;
}

.big-glyph {
  display: grid;
  flex: none;
  place-items: center;
  width: 44px;
  height: 44px;
  border-radius: 10px;
  background: var(--lovince-color-surface-sunken);
  font-family: 'JetBrainsMono Nerd Font', 'Symbols Nerd Font', monospace;
  font-size: 24px;
}

.details-name {
  margin: 0;
  font-size: 15px;
  font-weight: 600;
}

.wide {
  width: 100%;
  height: 30px;
}

.details-about {
  margin: 0;
  line-height: 1.5;
}

.facts {
  display: grid;
  gap: 4px;
  margin: 0;
}

.facts dt {
  margin-top: 8px;
  color: var(--lovince-color-fg-muted);
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.facts dd {
  margin: 0;
  line-height: 1.45;
}
</style>
