export const menuPanel = 'glass-float z-50 flex min-w-[200px] flex-col rounded-md border border-border bg-card p-1 font-sans text-[13px] text-foreground shadow-lg outline-none'

export const menuItem = 'flex min-h-7 cursor-pointer data-disabled:cursor-default data-disabled:opacity-50 items-center justify-between gap-6 rounded-sm px-2.5 py-1 text-left outline-none hover:bg-hover data-highlighted:bg-hover'

export const menuKeys = 'whitespace-nowrap font-sans text-[11px] text-subtle-foreground'

export const menuLine = 'mx-1.5 my-1 h-px bg-border'

export const quietButton = 'cursor-pointer text-muted-foreground transition-colors hover:bg-hover hover:text-foreground motion-reduce:transition-none'

const tones: Readonly<Record<string, string>> = {
  warning: 'text-warning',
  success: 'text-success',
  danger: 'text-destructive-ink',
  accent: 'text-primary-ink',
  muted: 'text-muted-foreground',
}

export const toneText = (tone: string | undefined) => (tone ? (tones[tone] ?? '') : '')

export const iconButton = `grid size-[26px] flex-none place-items-center rounded-md ${quietButton}`

export const sectionTitle = 'truncate text-[11px] font-semibold uppercase tracking-[0.06em] text-muted-foreground'

const action = 'inline-flex h-[30px] cursor-pointer items-center justify-center gap-1.5 rounded-md px-3.5 text-[13px] font-semibold disabled:cursor-default disabled:opacity-50'

export const outlineButton = `${action} border border-border-strong hover:bg-hover`

export const primaryButton = `${action} bg-primary text-primary-foreground hover:bg-primary-hover`

export const dangerButton = `${action} bg-destructive text-destructive-foreground`
