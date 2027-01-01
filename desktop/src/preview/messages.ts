export interface PreviewTheme {
  readonly dark: boolean
  readonly page: string
  readonly ink: string
  readonly quiet: string
  readonly accent: string
  readonly string: string
  readonly keyword: string
  readonly number: string
  readonly panel: string
  readonly line: string
  readonly motion: 'full' | 'subtle' | 'off'
}

export interface Guide {
  readonly name: string
  readonly title: string
  readonly group: string
  readonly text: string
}

export interface Library {
  readonly current: string
  readonly guides: readonly Guide[]
}

export type PreviewMessage =
  | {
      readonly kind: 'markdown'
      readonly buffer: number
      readonly path: string
      readonly text: string
      readonly line: number
      readonly theme: PreviewTheme
      readonly library?: Library
    }
  | { readonly kind: 'scroll'; readonly buffer: number; readonly line: number }
  | { readonly kind: 'close' }

export interface Notice {
  readonly name: string
  readonly payload: unknown
}

type Fields = Readonly<Record<string, unknown>>

const isFields = (value: unknown): value is Fields => typeof value === 'object' && value !== null && !Array.isArray(value)

const isColor = (value: unknown): value is string => typeof value === 'string' && /^#[0-9a-f]{6}$/i.test(value)

const isCount = (value: unknown): value is number => typeof value === 'number' && Number.isInteger(value) && value >= 0

const motions = ['full', 'subtle', 'off'] as const

const isMotion = (value: unknown): value is PreviewTheme['motion'] => motions.some((motion) => motion === value)

const colorKeys = ['page', 'ink', 'quiet', 'accent', 'string', 'keyword', 'number', 'panel', 'line'] as const

const readTheme = (value: unknown): PreviewTheme | null => {
  if (!isFields(value) || typeof value.dark !== 'boolean' || !isMotion(value.motion)) return null
  if (!colorKeys.every((key) => isColor(value[key]))) return null
  return value as unknown as PreviewTheme
}

const isGuide = (value: unknown): value is Guide =>
  isFields(value) && ['name', 'title', 'group', 'text'].every((key) => typeof value[key] === 'string')

const readLibrary = (value: unknown): Library | undefined => {
  if (!isFields(value) || typeof value.current !== 'string' || !Array.isArray(value.guides)) return undefined
  const guides = value.guides.filter(isGuide)
  return guides.length ? { current: value.current, guides } : undefined
}

export const readPreviewMessage = (payload: unknown): PreviewMessage | null => {
  if (!isFields(payload)) return null
  switch (payload.kind) {
    case 'close':
      return { kind: 'close' }
    case 'scroll':
      return isCount(payload.buffer) && isCount(payload.line) ? { kind: 'scroll', buffer: payload.buffer, line: payload.line } : null
    case 'markdown': {
      const theme = readTheme(payload.theme)
      if (!theme || !isCount(payload.buffer) || !isCount(payload.line)) return null
      if (typeof payload.text !== 'string' || typeof payload.path !== 'string') return null
      const library = readLibrary(payload.library)
      return { kind: 'markdown', buffer: payload.buffer, path: payload.path, text: payload.text, line: payload.line, theme, ...(library ? { library } : {}) }
    }
    default:
      return null
  }
}

export type AppMessage =
  | { readonly kind: 'open'; readonly url: string; readonly root: string; readonly title?: string }
  | { readonly kind: 'close'; readonly url?: string }

const isLocalUrl = (value: unknown): value is string => {
  if (typeof value !== 'string') return false
  try {
    const url = new URL(value)
    const host = url.hostname
    return /^https?:$/.test(url.protocol) && (host === 'localhost' || host.endsWith('.localhost') || host === '127.0.0.1' || host === '[::1]')
  } catch {
    return false
  }
}

export const readAppMessage = (payload: unknown): AppMessage | null => {
  if (!isFields(payload)) return null
  if (payload.kind === 'close') return isLocalUrl(payload.url) ? { kind: 'close', url: payload.url } : { kind: 'close' }
  if (payload.kind === 'open' && isLocalUrl(payload.url) && typeof payload.root === 'string') {
    const title = typeof payload.title === 'string' && payload.title.length <= 40 ? payload.title : undefined
    return { kind: 'open', url: payload.url, root: payload.root, title }
  }
  return null
}
