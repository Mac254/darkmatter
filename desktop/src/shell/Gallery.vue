<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import { LvDialogContent, LvDialogDescription, LvDialogOverlay, LvDialogPortal, LvDialogRoot, LvDialogTitle } from '@lovince/ui-vue/dialog'
import { LvIcon } from '@lovince/icons/vue'
import { computed, ref } from 'vue'
import ThemeMock from './ThemeMock.vue'
import { chooseFont, chooseTheme, downloadFont, fontLimits, gallery, galleryTabs, setFontSize, type GalleryTab } from './gallery'
import { chooseLook, shell, type Look } from './state'
import { iconButton, outlineButton, sectionTitle } from './ui'

type Shade = 'all' | 'dark' | 'light'

const shades: readonly { readonly id: Shade; readonly label: string }[] = [
  { id: 'all', label: 'All' },
  { id: 'dark', label: 'Dark' },
  { id: 'light', label: 'Light' },
]

const lookLabels: readonly { readonly id: Look; readonly label: string }[] = [
  { id: 'solid', label: 'Solid' },
  { id: 'glass', label: 'Glass' },
]

const tabLabels: Readonly<Record<GalleryTab, string>> = { themes: 'Themes', fonts: 'Fonts' }

const query = ref('')
const shade = ref<Shade>('all')
const sample = ref('const total = items.reduce((sum, item) => sum + item.price, 0) // => != === 0O 1lI')

const open = computed({
  get: () => gallery.open,
  set: (value: boolean) => {
    gallery.open = value
  },
})

const matches = (text: string) => text.toLowerCase().includes(query.value.trim().toLowerCase())

const themes = computed(() => gallery.themes.filter((theme) => (shade.value === 'all' || theme.background === shade.value) && matches(theme.label)))
const fonts = computed(() => gallery.installed.filter((font) => matches(font.family)))
const downloads = computed(() => gallery.downloads.filter((font) => matches(`${font.label} ${font.about}`)))
const currentLabel = computed(() => gallery.themes.find((theme) => theme.id === gallery.theme)?.label ?? '')

const fontStyle = (family: string) => ({ fontFamily: `"${family}", monospace`, fontSize: `${gallery.size}px` })

const segment = 'h-7 cursor-pointer rounded-sm px-3 text-[12px] font-medium text-muted-foreground hover:text-foreground aria-pressed:bg-background aria-pressed:text-foreground aria-pressed:shadow-sm'
const tab = 'relative h-10 cursor-pointer px-1 text-[13px] font-medium text-muted-foreground hover:text-foreground aria-selected:text-foreground aria-selected:after:absolute aria-selected:after:inset-x-0 aria-selected:after:bottom-0 aria-selected:after:h-0.5 aria-selected:after:bg-primary'
const card = 'group flex cursor-pointer flex-col gap-2 rounded-lg p-1.5 text-left outline-none transition-colors hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring motion-reduce:transition-none'
</script>

<template>
  <LvDialogRoot v-model:open="open">
    <LvDialogPortal>
      <LvDialogOverlay class="glass-scrim fixed inset-0 z-40 bg-scrim/35" />
      <LvDialogContent class="glass-float fixed top-1/2 left-1/2 z-41 flex h-[min(780px,calc(100vh-48px))] w-[min(1180px,calc(100vw-48px))] -translate-1/2 flex-col overflow-hidden rounded-lg border border-border bg-card text-foreground shadow-xl" data-ui-keys>
        <header class="flex shrink-0 items-center gap-6 border-b border-border px-5">
          <LvDialogTitle class="text-[15px] font-semibold">Look</LvDialogTitle>
          <div class="flex gap-5" role="tablist" aria-label="Look">
            <button v-for="name in galleryTabs" :key="name" :class="tab" role="tab" type="button" :aria-selected="gallery.tab === name" @click="gallery.tab = name">{{ tabLabels[name] }}</button>
          </div>
          <LvDialogDescription class="ml-auto truncate text-[12px] text-muted-foreground">
            <template v-if="gallery.tab === 'themes'">{{ currentLabel ? `Using ${currentLabel}` : 'Click a theme to use it' }}</template>
            <template v-else>{{ gallery.family ? `Using ${gallery.family}, ${gallery.size}` : 'Click a font to use it' }}</template>
          </LvDialogDescription>
          <LvButton :class="iconButton" aria-label="Close" @click="open = false"><LvIcon name="close" :size="14" /></LvButton>
        </header>

        <div class="flex shrink-0 flex-wrap items-center gap-3 px-5 py-3">
          <label class="flex h-8 min-w-[220px] flex-1 items-center gap-2 rounded-md border border-border bg-background px-2.5 text-[13px] focus-within:border-ring">
            <LvIcon name="search" :size="14" class="text-muted-foreground" />
            <input v-model="query" class="min-w-0 flex-1 bg-transparent outline-none" type="search" :placeholder="gallery.tab === 'themes' ? 'Search themes' : 'Search fonts'" :aria-label="gallery.tab === 'themes' ? 'Search themes' : 'Search fonts'" />
          </label>
          <template v-if="gallery.tab === 'themes'">
            <div class="flex rounded-md bg-muted p-0.5" role="group" aria-label="Shade">
              <button v-for="item in shades" :key="item.id" :class="segment" type="button" :aria-pressed="shade === item.id" @click="shade = item.id">{{ item.label }}</button>
            </div>
            <div class="flex items-center gap-2 text-[12px] text-muted-foreground">
              Panels
              <div class="flex rounded-md bg-muted p-0.5" role="group" aria-label="Panels">
                <button v-for="item in lookLabels" :key="item.id" :class="segment" type="button" :aria-pressed="shell.look === item.id" @click="chooseLook(item.id)">{{ item.label }}</button>
              </div>
            </div>
          </template>
          <div v-else class="flex items-center gap-2 text-[12px] text-muted-foreground">
            <LvButton :class="iconButton" aria-label="Smaller" :disabled="gallery.size <= fontLimits.smallest" @click="setFontSize(gallery.size - 1)">−</LvButton>
            <input class="w-32 accent-primary" type="range" :min="fontLimits.smallest" :max="fontLimits.largest" :value="gallery.size" aria-label="Font size" @change="setFontSize(Number(($event.target as HTMLInputElement).value))" @input="gallery.size = Number(($event.target as HTMLInputElement).value)" />
            <LvButton :class="iconButton" aria-label="Larger" :disabled="gallery.size >= fontLimits.largest" @click="setFontSize(gallery.size + 1)">+</LvButton>
            <span class="w-10 tabular-nums">{{ gallery.size }} px</span>
          </div>
        </div>

        <div v-if="gallery.tab === 'themes'" class="min-h-0 flex-1 overflow-y-auto px-5 pb-5">
          <p v-if="gallery.loading" class="py-16 text-center text-[13px] text-muted-foreground" role="status">Reading the colours of every theme. This happens once.</p>
          <p v-else-if="themes.length === 0" class="py-16 text-center text-[13px] text-muted-foreground">No theme matches “{{ query }}”.</p>
          <div v-else class="grid grid-cols-[repeat(auto-fill,minmax(250px,1fr))] gap-3">
            <button v-for="theme in themes" :key="theme.id" :class="card" type="button" :aria-pressed="theme.id === gallery.theme" @click="chooseTheme(theme.id)">
              <div class="rounded-md ring-offset-2 ring-offset-card" :class="theme.id === gallery.theme ? 'ring-2 ring-primary' : ''">
                <ThemeMock :palette="theme.palette" />
              </div>
              <div class="flex items-center gap-2 px-0.5 text-[13px]">
                <span class="truncate font-medium">{{ theme.label }}</span>
                <span class="text-[11px] text-muted-foreground">{{ theme.custom ? 'Yours' : theme.background === 'light' ? 'Light' : 'Dark' }}</span>
                <span v-if="theme.id === gallery.theme" class="ml-auto flex items-center gap-1 text-[11px] font-semibold text-primary-ink"><LvIcon name="success" :size="12" />In use</span>
              </div>
            </button>
          </div>
        </div>

        <div v-else class="min-h-0 flex-1 overflow-y-auto px-5 pb-5">
          <label class="mb-4 flex flex-col gap-1.5 text-[12px] text-muted-foreground">
            Sample text
            <input v-model="sample" class="h-8 rounded-md border border-border bg-background px-2.5 text-[13px] text-foreground outline-none focus:border-ring" type="text" />
          </label>
          <h3 :class="sectionTitle" class="mb-2">On this computer</h3>
          <p v-if="fonts.length === 0" class="py-6 text-[13px] text-muted-foreground">No installed coding font matches “{{ query }}”.</p>
          <ul class="mb-6 flex flex-col gap-1">
            <li v-for="font in fonts" :key="font.family">
              <button class="flex w-full cursor-pointer flex-col gap-1 rounded-md border px-3 py-2.5 text-left outline-none hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring" :class="font.family === gallery.family ? 'border-primary' : 'border-transparent'" type="button" :aria-pressed="font.family === gallery.family" @click="chooseFont(font.family)">
                <span class="flex items-center gap-2 text-[12px] text-muted-foreground">
                  <span class="font-medium text-foreground">{{ font.family }}</span>
                  <span v-if="font.icons">Has icons</span>
                  <span v-if="font.family === gallery.family" class="ml-auto flex items-center gap-1 font-semibold text-primary-ink"><LvIcon name="success" :size="12" />In use</span>
                </span>
                <span class="truncate whitespace-pre text-foreground" :style="fontStyle(font.family)">{{ sample }}</span>
              </button>
            </li>
          </ul>
          <template v-if="downloads.length > 0">
            <h3 :class="sectionTitle" class="mb-1">Download</h3>
            <p class="mb-2 text-[12px] text-muted-foreground">Free coding fonts. Each one shows here with its own letters once it is downloaded.</p>
            <ul class="grid grid-cols-[repeat(auto-fill,minmax(260px,1fr))] gap-2">
              <li v-for="font in downloads" :key="font.id" class="flex items-center gap-3 rounded-md border border-border px-3 py-2">
                <span class="flex min-w-0 flex-1 flex-col">
                  <span class="truncate text-[13px] font-medium">{{ font.label }}</span>
                  <span class="truncate text-[12px] text-muted-foreground">{{ font.about || (font.popular ? 'Popular' : 'Coding font') }}</span>
                </span>
                <LvButton :class="outlineButton" :disabled="gallery.downloading !== ''" @click="downloadFont(font.id)">{{ gallery.downloading === font.id ? 'Downloading…' : 'Download' }}</LvButton>
              </li>
            </ul>
          </template>
        </div>
      </LvDialogContent>
    </LvDialogPortal>
  </LvDialogRoot>
</template>
