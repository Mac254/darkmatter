import { invoke } from '@tauri-apps/api/core'
import { reactive } from 'vue'
import { readPreviewMessage, type PreviewTheme } from '../preview/messages'

export interface Tab {
  readonly id: number
  readonly label: string
  readonly path: string
  readonly modified: boolean
  readonly current: boolean
  readonly errors: number
}

export interface Entry {
  readonly name: string
  readonly path: string
  readonly folder: boolean
}

export interface Project {
  readonly name: string
  readonly path: string
}

export interface ClaudeState {
  readonly connected: boolean
  readonly open: boolean
  readonly review: { readonly file: string } | null
}

export interface ShellState {
  readonly root: string
  readonly project: string
  readonly branch: string | null
  readonly tabs: readonly Tab[]
  readonly welcome: boolean
  readonly file: {
    readonly path: string
    readonly filetype: string
    readonly modified: boolean
    readonly editing: boolean
  }
  readonly mode: string
  readonly problems: { readonly errors: number; readonly warnings: number }
  readonly tools: readonly string[]
  readonly recent: readonly Project[]
  readonly claude: ClaudeState
  readonly dark: boolean
}

export interface Command {
  readonly menu: string
  readonly name: string
  readonly about: string
  readonly shortcut: string
}

type Fields = Readonly<Record<string, unknown>>

const isFields = (value: unknown): value is Fields => typeof value === 'object' && value !== null && !Array.isArray(value)
const text = (value: unknown, fallback = '') => (typeof value === 'string' ? value : fallback)
const count = (value: unknown) => (typeof value === 'number' && Number.isFinite(value) ? value : 0)
const list = (value: unknown): readonly unknown[] => (Array.isArray(value) ? value : [])

const readTab = (value: unknown): Tab | null => {
  if (!isFields(value) || typeof value.id !== 'number') return null
  return {
    id: value.id,
    label: text(value.label, 'Untitled'),
    path: text(value.path),
    modified: value.modified === true,
    current: value.current === true,
    errors: count(value.errors),
  }
}

const readProject = (value: unknown): Project | null =>
  isFields(value) && typeof value.path === 'string' ? { name: text(value.name, value.path), path: value.path } : null

const readClaude = (value: unknown): ClaudeState => {
  const fields = isFields(value) ? value : {}
  const review = isFields(fields.review) ? { file: text(fields.review.file, 'a file') } : null
  return { connected: fields.connected === true, open: fields.open === true, review }
}

export const readState = (value: unknown): ShellState | null => {
  if (!isFields(value) || typeof value.root !== 'string') return null
  const file = isFields(value.file) ? value.file : {}
  const problems = isFields(value.problems) ? value.problems : {}
  return {
    root: value.root,
    project: text(value.project, value.root),
    branch: typeof value.branch === 'string' ? value.branch : null,
    tabs: list(value.tabs).map(readTab).filter((tab): tab is Tab => tab !== null),
    welcome: value.welcome === true,
    file: {
      path: text(file.path),
      filetype: text(file.filetype),
      modified: file.modified === true,
      editing: file.editing !== false,
    },
    mode: text(value.mode, 'Ready'),
    problems: { errors: count(problems.errors), warnings: count(problems.warnings) },
    tools: list(value.tools).filter((tool): tool is string => typeof tool === 'string'),
    recent: list(value.recent).map(readProject).filter((project): project is Project => project !== null),
    claude: readClaude(value.claude),
    dark: value.dark !== false,
  }
}

export const readCommands = (value: unknown): readonly Command[] =>
  list(isFields(value) ? value.items : undefined)
    .filter(isFields)
    .map((item) => ({ menu: text(item.menu), name: text(item.name), about: text(item.about), shortcut: text(item.shortcut) }))
    .filter((item) => item.menu !== '' && item.name !== '')

export interface Cursor {
  readonly line: number
  readonly column: number
}

export const readCursor = (value: unknown): Cursor | null =>
  isFields(value) && typeof value.line === 'number' && typeof value.column === 'number'
    ? { line: value.line, column: value.column }
    : null

export type View = 'files' | 'git' | 'extensions'

export const shell = reactive({
  state: null as ShellState | null,
  cursor: { line: 1, column: 1 } as Cursor,
  commands: [] as readonly Command[],
  sidebar: true,
  width: 260,
  previewSide: 'right' as 'left' | 'right' | 'top' | 'bottom',
  previewSize: 0,
  view: 'files' as View,
  palette: false,
  look: 'solid' as 'solid' | 'glass',
})

export type Action = 'open_file' | 'open_project' | 'switch' | 'close' | 'close_group' | 'set_look' | 'gallery_theme' | 'gallery_font' | 'gallery_download' | 'new_file' | 'save' | 'command' | 'claude' | 'review' | 'moved' | 'removed' | 'show_changes' | 'back' | 'forward' | 'split' | 'extensions' | 'extension' | 'apply_extensions' | 'close_map' | 'show_commit' | 'open_guide' | 'ready'

export const act = (name: Action, args: Readonly<Record<string, unknown>> = {}) =>
  invoke('ui_action', { name, args }).catch((reason: unknown) => {
    void invoke('trace', { message: `ui_action ${name} failed: ${String(reason)}` })
  })

export const run = (menu: string, name: string) => act('command', { menu, name })

export const claude = (what: 'toggle' | 'continue' | 'share') => act('claude', { what })

export const review = (answer: 'accept' | 'reject') => act('review', { answer })

export const focusEditor = () => {
  const active = document.activeElement
  if (active instanceof HTMLElement) active.blur()
}

export interface ShellTheme extends PreviewTheme {
  readonly error: string
  readonly warning: string
  readonly success: string
}

const isColor = (value: unknown): value is string => typeof value === 'string' && /^#[0-9a-f]{6}$/i.test(value)

export const readTheme = (value: unknown): ShellTheme | null => {
  if (!isFields(value)) return null
  const message = readPreviewMessage({ kind: 'markdown', buffer: 0, path: '', text: '', line: 0, theme: value })
  if (message?.kind !== 'markdown') return null
  const { error, warning, success } = value
  if (!isColor(error) || !isColor(warning) || !isColor(success)) return null
  return { ...message.theme, error, warning, success }
}

export const applyTheme = (theme: ShellTheme) => {
  const root = document.documentElement
  root.dataset.theme = theme.dark ? 'dark' : 'light'
  const mix = (amount: number) => `color-mix(in oklch, ${theme.ink} ${amount}%, ${theme.page})`
  const roles: Readonly<Record<string, string>> = {
    surface: theme.page,
    'surface-raised': theme.panel,
    'surface-sunken': mix(10),
    'surface-tonal': mix(8),
    fg: theme.ink,
    'fg-muted': theme.quiet,
    'fg-subtle': theme.quiet,
    'fg-on-accent': theme.page,
    line: theme.line,
    'line-strong': mix(24),
    accent: theme.accent,
    'accent-hover': `color-mix(in oklch, ${theme.accent} 88%, ${theme.ink})`,
    'accent-active': `color-mix(in oklch, ${theme.accent} 76%, ${theme.ink})`,
    'accent-subtle': `color-mix(in oklch, ${theme.accent} 16%, ${theme.page})`,
    'accent-ink': theme.accent,
    'focus-ring': theme.accent,
    danger: theme.error,
    'danger-ink': theme.error,
    'warning-ink': theme.warning,
    'success-ink': theme.success,
  }
  for (const [role, value] of Object.entries(roles)) root.style.setProperty(`--lovince-color-${role}`, value)
  root.style.setProperty('--glass-wash-1', theme.accent)
  root.style.setProperty('--glass-wash-2', theme.keyword)
  root.style.setProperty('--glass-wash-3', theme.string)
}

export const looks = ['solid', 'glass'] as const
export type Look = (typeof looks)[number]

export const isLook = (value: unknown): value is Look => looks.some((look) => look === value)

export const applyLook = (look: Look) => {
  shell.look = look
  document.documentElement.dataset.look = look
}

export const chooseLook = (look: Look) => {
  applyLook(look)
  void act('set_look', { name: look })
}
