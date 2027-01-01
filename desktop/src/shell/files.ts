import { invoke } from '@tauri-apps/api/core'
import { nextTick, reactive } from 'vue'
import { applyLayout, savedExpanded } from './layout'
import { act, focusEditor, shell, type Entry } from './state'

export type Draft =
  | { readonly kind: 'file' | 'folder'; readonly parent: string; value: string; error: string }
  | { readonly kind: 'rename'; readonly entry: Entry; value: string; error: string }

export const files = reactive({
  children: new Map<string, readonly Entry[]>(),
  kinds: new Map<string, boolean>(),
  expanded: [] as string[],
  selected: undefined as string | undefined,
  draft: null as Draft | null,
  binning: null as Entry | null,
  notice: '',
  root: '',
})

let noticeTimer: ReturnType<typeof setTimeout> | undefined

export const notify = (text: string) => {
  files.notice = text
  clearTimeout(noticeTimer)
  noticeTimer = setTimeout(() => (files.notice = ''), 4000)
}

const root = () => shell.state?.root ?? ''
const parentOf = (path: string) => path.slice(0, path.lastIndexOf('/')) || '/'
const nameOf = (path: string) => path.slice(path.lastIndexOf('/') + 1)
const within = (path: string, folder: string) => path === folder || path.startsWith(`${folder}/`)
const reason = (error: unknown) => (typeof error === 'string' ? error : String(error))

export const entryOf = (path: string): Entry | null => {
  const folder = files.kinds.get(path)
  return folder === undefined ? null : { name: nameOf(path), path, folder }
}

export const relativePath = (path: string) => {
  const base = root()
  return base && path.startsWith(`${base}/`) ? path.slice(base.length + 1) : path
}

export const load = async (folder: string) => {
  const entries = await invoke<Entry[]>('list_folder', { path: folder }).catch(() => [])
  for (const entry of entries) files.kinds.set(entry.path, entry.folder)
  files.children.set(folder, entries)
}

export const refresh = () => {
  const base = root()
  if (!base) return
  for (const folder of [base, ...files.expanded]) void load(folder)
}

export const reset = () => {
  if (files.root === root()) return
  files.root = root()
  files.children.clear()
  files.kinds.clear()
  files.draft = null
  files.expanded = root() ? savedExpanded(root()) : []
  if (!root()) return
  applyLayout(root())
  for (const folder of [root(), ...files.expanded]) void load(folder)
}

export const collapseAll = () => {
  files.expanded = []
}

const expand = (folders: readonly string[]) => {
  files.expanded = [...new Set([...files.expanded, ...folders.filter((folder) => folder !== root())])]
}

const folderFor = (path: string | undefined) => {
  if (!path || !files.kinds.has(path)) return root()
  return files.kinds.get(path) ? path : parentOf(path)
}

export const startCreate = (kind: 'file' | 'folder', from = files.selected) => {
  const parent = folderFor(from)
  expand([parent])
  files.draft = { kind, parent, value: '', error: '' }
}

export const startRename = (entry: Entry) => {
  files.draft = { kind: 'rename', entry, value: entry.name, error: '' }
}

export const cancelDraft = () => {
  const draft = files.draft
  files.draft = null
  if (draft?.kind === 'rename') void focusRow(draft.entry.path)
}

const focusRow = async (path: string) => {
  await nextTick()
  const row = document.querySelector(`[role="treeitem"][data-value="${CSS.escape(path)}"]`)
  if (row instanceof HTMLElement) {
    row.scrollIntoView({ block: 'nearest' })
    row.focus({ preventScroll: true })
  }
}

const finishRename = async (entry: Entry, name: string) => {
  const to = await invoke<string>('rename_entry', { root: root(), path: entry.path, name })
  files.draft = null
  files.expanded = files.expanded.map((folder) => (within(folder, entry.path) ? to + folder.slice(entry.path.length) : folder))
  await load(parentOf(entry.path))
  files.selected = to
  void act('moved', { from: entry.path, to })
  await focusRow(to)
}

const finishCreate = async (kind: 'file' | 'folder', parent: string, name: string) => {
  const made = await invoke<string>('create_entry', { root: root(), parent, name, folder: kind === 'folder' })
  files.draft = null
  const chain: string[] = []
  for (let folder = parentOf(made); folder.length > parent.length; folder = parentOf(folder)) chain.unshift(folder)
  expand([parent, ...chain, ...(kind === 'folder' ? [made] : [])])
  await load(parent)
  for (const folder of chain) await load(folder)
  files.selected = made
  if (kind === 'file') {
    void act('open_file', { path: made })
    focusEditor()
  } else {
    await focusRow(made)
  }
}

export const commitDraft = async () => {
  const draft = files.draft
  if (!draft) return
  try {
    if (draft.kind === 'rename') {
      if (draft.value.trim() === draft.entry.name) return cancelDraft()
      await finishRename(draft.entry, draft.value)
    } else {
      await finishCreate(draft.kind, draft.parent, draft.value)
    }
  } catch (error) {
    if (files.draft === draft) draft.error = reason(error)
  }
}

export const askBin = (entry: Entry) => {
  files.binning = entry
}

export const bin = async () => {
  const entry = files.binning
  files.binning = null
  if (!entry) return
  try {
    await invoke('trash_entry', { root: root(), path: entry.path })
    files.expanded = files.expanded.filter((folder) => !within(folder, entry.path))
    if (files.selected && within(files.selected, entry.path)) files.selected = undefined
    await load(parentOf(entry.path))
    void act('removed', { path: entry.path })
    notify(`Moved ${entry.name} to the bin.`)
  } catch (error) {
    notify(reason(error))
  }
}

export const copyPath = async (path: string, relative: boolean) => {
  const text = relative ? relativePath(path) : path
  try {
    await navigator.clipboard.writeText(text)
    notify(`Copied ${text}`)
  } catch {
    notify('Could not copy the path.')
  }
}

export const reveal = async (path: string) => {
  const base = root()
  if (!base || !path.startsWith(`${base}/`)) return
  shell.sidebar = true
  shell.view = 'files'
  const chain: string[] = []
  for (let folder = parentOf(path); folder.length > base.length; folder = parentOf(folder)) chain.unshift(folder)
  for (const folder of chain) if (!files.children.has(folder)) await load(folder)
  expand(chain)
  files.selected = path
  await focusRow(path)
}
