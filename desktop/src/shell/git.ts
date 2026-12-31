import { invoke } from '@tauri-apps/api/core'
import { reactive } from 'vue'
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

export const refreshGit = async () => {
  if (!root()) return
  git.status = await invoke<Status>('git_status', { root: root() }).catch(() => null)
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
