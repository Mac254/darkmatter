const named: Readonly<Record<string, string>> = {
  Enter: 'CR',
  Escape: 'Esc',
  Backspace: 'BS',
  Tab: 'Tab',
  Delete: 'Del',
  Insert: 'Insert',
  Home: 'Home',
  End: 'End',
  PageUp: 'PageUp',
  PageDown: 'PageDown',
  ArrowUp: 'Up',
  ArrowDown: 'Down',
  ArrowLeft: 'Left',
  ArrowRight: 'Right',
  ' ': 'Space',
}

const ignored = new Set(['Shift', 'Control', 'Alt', 'Meta', 'CapsLock', 'NumLock', 'Dead', 'Process', 'Unidentified', 'Compose'])

const escaped: Readonly<Record<string, string>> = { '<': 'lt', '\\': 'Bslash', '|': 'Bar' }

interface Modifiers {
  readonly ctrlKey: boolean
  readonly altKey: boolean
  readonly metaKey: boolean
  readonly shiftKey: boolean
}

export const modifierPrefix = (event: Modifiers, withShift: boolean): string =>
  `${event.ctrlKey ? 'C-' : ''}${event.altKey ? 'M-' : ''}${event.metaKey ? 'D-' : ''}${withShift && event.shiftKey ? 'S-' : ''}`

export const toNvimKey = (event: Modifiers & { readonly key: string }): string | null => {
  const { key } = event
  if (ignored.has(key)) return null
  const special = named[key] ?? (/^F\d{1,2}$/.test(key) ? key : undefined)
  if (special) {
    const prefix = modifierPrefix(event, true)
    if (key === ' ' && prefix === '') return ' '
    return `<${prefix}${special}>`
  }
  if ([...key].length !== 1) return null
  const chorded = event.ctrlKey || event.altKey || event.metaKey
  const shiftedLetter = chorded && event.shiftKey && /^[A-Z]$/.test(key)
  const body = shiftedLetter ? key.toLowerCase() : (escaped[key] ?? key)
  if (!chorded) return escaped[key] ? `<${body}>` : key
  return `<${modifierPrefix(event, shiftedLetter)}${body}>`
}

export const mouseModifier = (event: Modifiers): string => modifierPrefix(event, true).replaceAll('-', '')
