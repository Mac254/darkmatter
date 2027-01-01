import { invoke } from '@tauri-apps/api/core'
import { reactive } from 'vue'
import { shell } from './state'

export interface Commit {
  readonly hash: string
  readonly parents: readonly string[]
  readonly author: string
  readonly time: number
  readonly refs: readonly string[]
  readonly subject: string
}

export interface Line {
  readonly from: number
  readonly to: number
  readonly half: 'top' | 'bottom' | 'full'
  readonly lane: number
}

export interface Row {
  readonly commit: Commit
  readonly lane: number
  readonly lines: readonly Line[]
  readonly width: number
}

const place = (lanes: (string | null)[], hash: string, avoid = -1) => {
  const free = lanes.findIndex((value, index) => value === null && index !== avoid)
  if (free >= 0) {
    lanes[free] = hash
    return free
  }
  lanes.push(hash)
  return lanes.length - 1
}

export const layout = (commits: readonly Commit[]): Row[] => {
  const lanes: (string | null)[] = []
  return commits.map((commit) => {
    const lines: Line[] = []
    const expected = lanes.indexOf(commit.hash)
    const lane = expected >= 0 ? expected : place(lanes, commit.hash)
    lanes.forEach((value, index) => {
      if (value === null || (expected < 0 && index === lane)) return
      if (value === commit.hash) lines.push({ from: index, to: lane, half: 'top', lane: index })
      else lines.push({ from: index, to: index, half: 'full', lane: index })
    })
    lanes.forEach((value, index) => {
      if (value === commit.hash) lanes[index] = null
    })
    commit.parents.forEach((parent, order) => {
      const existing = lanes.indexOf(parent)
      if (existing >= 0) {
        lines.push({ from: lane, to: existing, half: 'bottom', lane: existing })
        return
      }
      const target = order === 0 && lanes[lane] === null ? lane : place(lanes, parent, order === 0 ? -1 : lane)
      if (order === 0) lanes[target] = parent
      lines.push({ from: lane, to: target, half: 'bottom', lane: target })
    })
    while (lanes.length > 0 && lanes[lanes.length - 1] === null) lanes.pop()
    const width = Math.max(lane, ...lines.map((line) => Math.max(line.from, line.to))) + 1
    return { commit, lane, lines, width }
  })
}

export const ago = (seconds: number, now = Date.now() / 1000) => {
  const gone = Math.max(0, now - seconds)
  const steps: readonly (readonly [number, string])[] = [
    [31536000, 'year'],
    [2592000, 'month'],
    [604800, 'week'],
    [86400, 'day'],
    [3600, 'hour'],
    [60, 'minute'],
  ]
  for (const [size, name] of steps) {
    const count = Math.floor(gone / size)
    if (count >= 1) return `${count} ${name}${count === 1 ? '' : 's'} ago`
  }
  return 'just now'
}

export const history = reactive({
  open: localStorage.getItem('darkmatter.history') !== 'closed',
  commits: [] as Commit[],
  limit: 100,
  loading: false,
})

export const loadHistory = async () => {
  const root = shell.state?.root
  if (!root || !history.open) return
  history.loading = true
  try {
    history.commits = await invoke<Commit[]>('git_history', { root, limit: history.limit }).catch(() => [])
  } finally {
    history.loading = false
  }
}

export const toggleHistory = () => {
  history.open = !history.open
  localStorage.setItem('darkmatter.history', history.open ? 'open' : 'closed')
  void loadHistory()
}

export const moreHistory = () => {
  history.limit += 200
  void loadHistory()
}
