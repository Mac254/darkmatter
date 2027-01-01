<script setup lang="ts">
import { iconButton, quietButton, sectionTitle } from './ui'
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

const install = 'h-6 flex-none cursor-pointer rounded-md bg-primary px-2.5 text-xs text-primary-foreground hover:bg-primary-hover'
const remove = 'h-6 flex-none cursor-pointer rounded-md border border-border-strong px-2.5 text-xs text-foreground hover:bg-hover'
const section = 'mt-2.5 mb-1 px-3.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-muted-foreground'
const row = 'flex cursor-pointer items-center gap-2.5 py-1.5 pr-3 pl-3.5 outline-none hover:bg-hover focus-visible:bg-hover'
const textColumn = 'flex min-w-0 flex-1 flex-col'
</script>

<template>
  <section class="flex h-full min-w-0 flex-col bg-card text-[13px]" aria-label="Extensions">
    <header class="flex h-9 items-center gap-0.5 pr-1.5 pl-3.5">
      <span :class="[sectionTitle, 'flex-1']">Extensions</span>
      <Tip label="Refresh">
        <LvButton :class="iconButton" aria-label="Refresh" @click="loadExtensions()">
          <AppIcon name="refresh" :size="14" />
        </LvButton>
      </Tip>
    </header>

    <div class="mx-3 mb-2.5 flex items-center gap-1.5 rounded-md border border-border-strong bg-muted px-2 text-muted-foreground focus-within:border-ring">
      <AppIcon name="search" :size="13" />
      <input v-model="extensions.query" class="h-7 min-w-0 flex-1 bg-transparent text-foreground outline-none" type="search" placeholder="Search extensions" aria-label="Search extensions" data-ui-keys />
    </div>

    <div v-if="extensions.changed" class="mx-3 mb-2.5 flex items-center gap-2 rounded-md bg-primary-subtle px-2.5 py-2 text-xs" role="status">
      <span class="flex-1">Changes take effect after they are applied.</span>
      <LvButton :class="install" @click="applyExtensions()">Apply now</LvButton>
    </div>

    <div v-if="selected" class="flex flex-1 flex-col gap-3 overflow-auto px-3.5 pt-1 pb-4" aria-live="polite">
      <LvButton :class="[quietButton, '-ml-1.5 self-start rounded-md px-1.5 py-[3px] text-xs']" @click="extensions.selected = null">‹ All extensions</LvButton>
      <div class="flex items-center gap-3">
        <span class="grid size-11 flex-none place-items-center rounded-lg bg-muted font-icons text-2xl" :style="{ color: selected.color ?? undefined }" aria-hidden="true">{{ selected.icon }}</span>
        <div :class="textColumn">
          <h2 class="text-[15px] font-semibold">{{ selected.name }}</h2>
          <span class="truncate text-xs text-muted-foreground">{{ selected.category }} · {{ selected.installed ? 'Installed' : 'Not installed' }}</span>
        </div>
      </div>
      <LvButton v-if="selected.installed" :class="[remove, 'h-[30px] w-full']" @click="setExtension(selected.id, false)">Remove</LvButton>
      <LvButton v-else :class="[install, 'h-[30px] w-full']" @click="setExtension(selected.id, true)">Install</LvButton>
      <p class="leading-normal">{{ selected.about }}.</p>
      <dl class="grid gap-1 [&_dd]:leading-[1.45] [&_dt]:mt-2 [&_dt]:text-[11px] [&_dt]:font-semibold [&_dt]:uppercase [&_dt]:tracking-[0.06em] [&_dt]:text-muted-foreground">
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

    <div v-else class="flex-1 overflow-y-auto pb-3">
      <p v-if="extensions.loaded && shown.length === 0" class="px-3.5 py-2 text-muted-foreground">No extension matches “{{ extensions.query }}”.</p>

      <template v-if="installed.length">
        <h3 :class="section">Installed <span class="ml-1 font-medium">{{ installed.length }}</span></h3>
        <div v-for="item in installed" :key="item.id" :class="row" role="button" tabindex="0" :aria-label="`${item.name} details`" @click="choose(item)" @keydown.enter.self="choose(item)">
          <span class="w-[18px] flex-none text-center font-icons text-base" :style="{ color: item.color ?? undefined }" aria-hidden="true">{{ item.icon }}</span>
          <div :class="textColumn">
            <span class="truncate text-foreground">{{ item.name }}</span>
            <span class="truncate text-xs text-muted-foreground">{{ item.about }}</span>
          </div>
          <LvButton :class="remove" :aria-label="`Remove ${item.name}`" @click.stop="setExtension(item.id, false)">Remove</LvButton>
        </div>
      </template>

      <template v-for="[category, items] in groups" :key="category">
        <h3 :class="section">{{ category }} <span class="ml-1 font-medium">{{ items.length }}</span></h3>
        <div v-for="item in items" :key="item.id" :class="row" role="button" tabindex="0" :aria-label="`${item.name} details`" @click="choose(item)" @keydown.enter.self="choose(item)">
          <span class="w-[18px] flex-none text-center font-icons text-base" :style="{ color: item.color ?? undefined }" aria-hidden="true">{{ item.icon }}</span>
          <div :class="textColumn">
            <span class="truncate text-foreground">{{ item.name }}</span>
            <span class="truncate text-xs text-muted-foreground">{{ item.about }}</span>
          </div>
          <LvButton :class="install" :aria-label="`Install ${item.name}`" @click.stop="setExtension(item.id, true)">Install</LvButton>
        </div>
      </template>
    </div>
  </section>
</template>
