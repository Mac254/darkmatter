import { reactive } from 'vue'
import { act } from './state'

export interface Extension {
  readonly id: string
  readonly name: string
  readonly category: string
  readonly about: string
  readonly installed: boolean
  readonly included: boolean
  readonly needs: string | null
  readonly types: readonly string[]
  readonly icon: string
  readonly color: string | null
}

export const extensions = reactive({
  items: [] as readonly Extension[],
  changed: false,
  query: '',
  loaded: false,
  selected: null as string | null,
})

const isRecord = (value: unknown): value is Record<string, unknown> => typeof value === 'object' && value !== null

const readExtension = (value: unknown): Extension | null => {
  if (!isRecord(value)) return null
  const { id, name, category, about, installed, included, needs, types, icon, color } = value
  if (typeof id !== 'string' || typeof name !== 'string' || typeof category !== 'string') return null
  return {
    id,
    name,
    category,
    about: typeof about === 'string' ? about : '',
    installed: installed === true,
    included: included === true,
    needs: typeof needs === 'string' ? needs : null,
    types: Array.isArray(types) ? types.filter((type): type is string => typeof type === 'string') : [],
    icon: typeof icon === 'string' ? icon : '',
    color: typeof color === 'string' ? color : null,
  }
}

export const readExtensions = (payload: unknown) => {
  if (!isRecord(payload) || !Array.isArray(payload.items)) return
  extensions.items = payload.items.map(readExtension).filter((item): item is Extension => item !== null)
  extensions.changed = payload.changed === true
  extensions.loaded = true
}

export const loadExtensions = () => act('extensions')
export const setExtension = (id: string, enabled: boolean) => act('extension', { id, enabled })
export const applyExtensions = () => act('apply_extensions')
