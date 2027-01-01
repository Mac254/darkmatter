import { invoke } from '@tauri-apps/api/core'
import { computed, reactive } from 'vue'
import { shell } from './state'

export interface Change {
  readonly path: string
  readonly from: string | null
  readonly staged: string | null
  readonly unstaged: string | null
}

export interface Status {
  readonly repository: boolean
  readonly branch: string | null
  readonly upstream: boolean
  readonly ahead: number
  readonly behind: number
  readonly changes: readonly Change[]
}

export const git = reactive({
  status: null as Status | null,
  message: '',
  error: '',
  notice: '',
  busy: false,
})

const root = () => shell.state?.root ?? ''
const reason = (error: unknown) => (typeof error === 'string' ? error : String(error))
let noticeTimer: ReturnType<typeof setTimeout> | undefined

const notify = (text: string) => {
  git.notice = text
  clearTimeout(noticeTimer)
  noticeTimer = setTimeout(() => (git.notice = ''), 4000)
}

let refreshing = false

export const refreshGit = async () => {
  if (!root() || refreshing) return
  refreshing = true
  try {
    git.status = await invoke<Status>('git_status', { root: root() }).catch(() => null)
  } finally {
    refreshing = false
  }
}

const runGit = async (command: string, args: Readonly<Record<string, unknown>>) => {
  git.error = ''
  try {
    await invoke(command, { root: root(), ...args })
  } catch (error) {
    git.error = reason(error)
  }
  await refreshGit()
}

export const stage = (paths: readonly string[]) => runGit('git_stage', { paths })
export const unstage = (paths: readonly string[]) => runGit('git_unstage', { paths })

export const commit = async () => {
  const status = git.status
  if (!status || git.busy) return
  const all = !status.changes.some((change) => change.staged !== null)
  git.busy = true
  git.error = ''
  try {
    const hash = await invoke<string>('git_commit', { root: root(), message: git.message, all })
    git.message = ''
    notify(`Committed ${hash}`)
  } catch (error) {
    git.error = reason(error)
  } finally {
    git.busy = false
  }
  await refreshGit()
}

export const later = () => {
  for (const delay of [1500, 5000, 12000]) setTimeout(() => void refreshGit(), delay)
}

export const kindOf = (letter: string | null) => {
  switch (letter) {
    case 'M':
    case 'T':
      return { label: 'Changed', short: 'M', tone: 'warning' }
    case 'A':
      return { label: 'Added', short: 'A', tone: 'success' }
    case '?':
      return { label: 'New, not tracked yet', short: 'U', tone: 'success' }
    case 'D':
      return { label: 'Deleted', short: 'D', tone: 'danger' }
    case 'R':
    case 'C':
      return { label: 'Renamed', short: 'R', tone: 'accent' }
    case 'U':
      return { label: 'Conflict to resolve', short: '!', tone: 'danger' }
    default:
      return { label: 'Changed', short: '•', tone: 'muted' }
  }
}

export interface Mark {
  readonly label: string
  readonly short: string
  readonly tone: string
}

const weight: Readonly<Record<string, number>> = { danger: 4, warning: 3, success: 2, accent: 1, muted: 0 }

export const marks = computed(() => {
  const files = new Map<string, Mark>()
  const folders = new Map<string, Mark>()
  const base = root()
  if (!git.status || !base) return { files, folders }
  for (const change of git.status.changes) {
    const mark = kindOf(change.unstaged ?? change.staged)
    const path = `${base}/${change.path}`
    files.set(path, mark)
    let folder = path.slice(0, path.lastIndexOf('/'))
    while (folder.length > base.length) {
      const current = folders.get(folder)
      if (!current || (weight[mark.tone] ?? 0) > (weight[current.tone] ?? 0)) folders.set(folder, mark)
      folder = folder.slice(0, folder.lastIndexOf('/'))
    }
  }
  return { files, folders }
})
