import { reactive } from 'vue'
import { slug } from './markdown'
import type { Guide } from './messages'

export interface Section {
  readonly title: string
  readonly id: string
  readonly level: number
  readonly body: string
}

export interface Found {
  readonly guide: Guide
  readonly sections: readonly Section[]
}

export const reading = reactive({ trail: [] as string[], step: -1, pending: '' })

const plain = (text: string) => text.replace(/[`*_]/g, '').trim()

export const sectionsOf = (text: string): readonly Section[] => {
  const sections: { title: string; id: string; level: number; body: string[] }[] = []
  const used = new Map<string, number>()
  let fenced = false
  for (const line of text.split('\n')) {
    if (/^\s*(```|~~~)/.test(line)) fenced = !fenced
    const heading = fenced ? null : /^(#{1,6})\s+(.*?)\s*#*\s*$/.exec(line)
    if (!heading) {
      sections.at(-1)?.body.push(line)
      continue
    }
    const title = heading[2] ?? ''
    const base = slug(title) || 'section'
    const count = used.get(base) ?? 0
    used.set(base, count + 1)
    sections.push({ title: plain(title), id: count === 0 ? base : `${base}-${count}`, level: heading[1]?.length ?? 1, body: [] })
  }
  return sections
    .filter((section) => section.level === 2 || section.level === 3)
    .map((section) => ({ title: section.title, id: section.id, level: section.level, body: section.body.join(' ').toLowerCase() }))
}

export const search = (guides: readonly Guide[], query: string, limit = 60): readonly Found[] => {
  const words = query.trim().toLowerCase()
  if (!words) return []
  const found: Found[] = []
  let left = limit
  for (const guide of guides) {
    if (left <= 0) break
    const titleMatches = guide.title.toLowerCase().includes(words)
    const sections = sectionsOf(guide.text)
      .filter((section) => section.title.toLowerCase().includes(words) || section.body.includes(words))
      .slice(0, left)
    if (sections.length || titleMatches) {
      found.push({ guide, sections })
      left -= Math.max(sections.length, 1)
    }
  }
  return found
}

export const guideLink = (href: string) => {
  const match = /^(?:\.\/)?([\w-]+)\.md(?:#(.*))?$/.exec(href)
  if (!match?.[1]) return null
  return { name: match[1], anchor: match[2] ? decodeURIComponent(match[2]) : '' }
}
