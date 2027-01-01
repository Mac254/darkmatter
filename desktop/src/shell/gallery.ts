import { reactive } from 'vue'
import { act } from './state'

export interface Palette {
  readonly dark: boolean
  readonly page: string
  readonly panel: string
  readonly ink: string
  readonly quiet: string
  readonly line: string
  readonly accent: string
  readonly string: string
  readonly keyword: string
  readonly number: string
  readonly type: string
}

export interface ThemeCard {
  readonly id: string
  readonly label: string
  readonly background: 'dark' | 'light'
  readonly custom: boolean
  readonly palette: Palette
}

export interface FontChoice {
  readonly family: string
  readonly icons: boolean
}

export interface FontDownload {
  readonly id: string
  readonly label: string
  readonly about: string
  readonly popular: boolean
}

export const galleryTabs = ['themes', 'fonts'] as const
export type GalleryTab = (typeof galleryTabs)[number]

export const gallery = reactive({
  open: false,
  tab: 'themes' as GalleryTab,
  loading: false,
  themes: [] as readonly ThemeCard[],
  theme: '',
  installed: [] as readonly FontChoice[],
  downloads: [] as readonly FontDownload[],
  family: '',
  size: 12,
  downloading: '',
})

type Fields = Readonly<Record<string, unknown>>

const isFields = (value: unknown): value is Fields => typeof value === 'object' && value !== null && !Array.isArray(value)
const isColor = (value: unknown): value is string => typeof value === 'string' && /^#[0-9a-f]{6}$/i.test(value)
const isText = (value: unknown, limit = 120): value is string => typeof value === 'string' && value.length <= limit
const colorNames = ['page', 'panel', 'ink', 'quiet', 'line', 'accent', 'string', 'keyword', 'number', 'type'] as const

const readPalette = (value: unknown): Palette | null => {
  if (!isFields(value) || typeof value.dark !== 'boolean') return null
  if (!colorNames.every((name) => isColor(value[name]))) return null
  const color = (name: (typeof colorNames)[number]) => String(value[name])
  return {
    dark: value.dark,
    page: color('page'),
    panel: color('panel'),
    ink: color('ink'),
    quiet: color('quiet'),
    line: color('line'),
    accent: color('accent'),
    string: color('string'),
    keyword: color('keyword'),
    number: color('number'),
    type: color('type'),
  }
}

const readTheme = (value: unknown): ThemeCard | null => {
  if (!isFields(value) || !isText(value.id) || !isText(value.label)) return null
  const palette = readPalette(value.palette)
  if (!palette) return null
  return { id: value.id, label: value.label, background: value.background === 'light' ? 'light' : 'dark', custom: value.custom === true, palette }
}

const readFont = (value: unknown): FontChoice | null =>
  isFields(value) && isText(value.family) && value.family !== '' ? { family: value.family, icons: value.icons === true } : null

const readDownload = (value: unknown): FontDownload | null => {
  if (!isFields(value) || !isText(value.id) || !isText(value.label)) return null
  return { id: value.id, label: value.label, about: isText(value.about) ? value.about : '', popular: value.popular === true }
}

const present = <T>(item: T | null): item is T => item !== null

const readList = <T>(value: unknown, read: (item: unknown) => T | null): readonly T[] => (Array.isArray(value) ? value.map(read).filter(present) : [])

const isTab = (value: unknown): value is GalleryTab => galleryTabs.some((tab) => tab === value)

export const onGallery = (payload: unknown) => {
  if (!isFields(payload)) return
  if (isTab(payload.tab)) gallery.tab = payload.tab
  if (isText(payload.theme)) gallery.theme = payload.theme
  gallery.loading = payload.loading === true
  if (Array.isArray(payload.themes)) gallery.themes = readList(payload.themes, readTheme)
  gallery.open = true
}

export const onGalleryFonts = (payload: unknown) => {
  if (!isFields(payload)) return
  gallery.installed = readList(payload.installed, readFont)
  gallery.downloads = readList(payload.downloads, readDownload)
  gallery.downloading = isText(payload.downloading) ? payload.downloading : ''
}

let fontChange = 0

export const onGalleryFont = (payload: unknown) => {
  if (!isFields(payload)) return
  if (typeof payload.change === 'number' && payload.change < fontChange) return
  if (isText(payload.family)) gallery.family = payload.family
  if (typeof payload.size === 'number') gallery.size = payload.size
}

export const onGalleryTheme = (payload: unknown) => {
  if (isFields(payload) && isText(payload.id)) gallery.theme = payload.id
}

export const chooseTheme = (id: string) => {
  gallery.theme = id
  void act('gallery_theme', { id })
}

export const chooseFont = (family: string) => {
  gallery.family = family
  fontChange += 1
  void act('gallery_font', { family, change: fontChange })
}

export const fontLimits = { smallest: 8, largest: 32 } as const

let sizeTimer: ReturnType<typeof setTimeout> | undefined

export const setFontSize = (size: number) => {
  const next = Math.min(fontLimits.largest, Math.max(fontLimits.smallest, Math.round(size)))
  if (next === gallery.size) return
  gallery.size = next
  fontChange += 1
  const change = fontChange
  clearTimeout(sizeTimer)
  sizeTimer = setTimeout(() => void act('gallery_font', { size: next, change }), 300)
}

export const downloadFont = (id: string) => {
  gallery.downloading = id
  void act('gallery_download', { id })
}
