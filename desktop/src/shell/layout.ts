import { watch } from 'vue'
import { files } from './files'
import { shell, type View } from './state'

interface Layout {
  readonly sidebar: boolean
  readonly view: View
  readonly width: number
  readonly expanded: readonly string[]
}

const views: readonly View[] = ['files', 'git', 'extensions']
const keyOf = (root: string) => `darkmatter.layout:${root}`

const isView = (value: unknown): value is View => typeof value === 'string' && (views as readonly string[]).includes(value)

const read = (root: string): Partial<Layout> => {
  try {
    const value: unknown = JSON.parse(localStorage.getItem(keyOf(root)) ?? '{}')
    return typeof value === 'object' && value !== null ? (value as Partial<Layout>) : {}
  } catch {
    return {}
  }
}

export const savedExpanded = (root: string) => {
  const expanded = read(root).expanded
  return Array.isArray(expanded) ? expanded.filter((path): path is string => typeof path === 'string' && path.startsWith(`${root}/`)) : []
}

export const applyLayout = (root: string) => {
  const saved = read(root)
  if (typeof saved.sidebar === 'boolean') shell.sidebar = saved.sidebar
  if (isView(saved.view)) shell.view = saved.view
  if (typeof saved.width === 'number' && saved.width >= 180 && saved.width <= 560) shell.width = saved.width
}

let timer: ReturnType<typeof setTimeout> | undefined

const save = () => {
  const root = files.root
  if (!root) return
  const layout: Layout = { sidebar: shell.sidebar, view: shell.view, width: shell.width, expanded: [...files.expanded] }
  try {
    localStorage.setItem(keyOf(root), JSON.stringify(layout))
  } catch {
    return
  }
}

export const keepLayout = () =>
  watch(
    () => [shell.sidebar, shell.view, shell.width, files.expanded.length, files.expanded.join('\n')],
    () => {
      clearTimeout(timer)
      timer = setTimeout(save, 300)
    },
  )
