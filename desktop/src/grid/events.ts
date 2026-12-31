export type Cell = readonly [text: string, hl: number, repeat: number]

export interface Attr {
  readonly fg?: number
  readonly bg?: number
  readonly sp?: number
  readonly reverse: boolean
  readonly bold: boolean
  readonly italic: boolean
  readonly underline: boolean
  readonly undercurl: boolean
  readonly strikethrough: boolean
}

export interface CursorMode {
  readonly name: string
  readonly shape?: 'block' | 'horizontal' | 'vertical'
  readonly percentage?: number
  readonly attr?: number
}

export type RedrawEvent =
  | { readonly kind: 'grid_resize'; readonly grid: number; readonly width: number; readonly height: number }
  | { readonly kind: 'grid_clear'; readonly grid: number }
  | { readonly kind: 'grid_destroy'; readonly grid: number }
  | { readonly kind: 'grid_cursor_goto'; readonly grid: number; readonly row: number; readonly col: number }
  | {
      readonly kind: 'grid_scroll'
      readonly grid: number
      readonly top: number
      readonly bot: number
      readonly left: number
      readonly right: number
      readonly rows: number
    }
  | { readonly kind: 'grid_line'; readonly grid: number; readonly row: number; readonly col: number; readonly cells: readonly Cell[] }
  | { readonly kind: 'default_colors'; readonly fg: number; readonly bg: number; readonly sp: number }
  | { readonly kind: 'hl_attr'; readonly id: number; readonly attr: Attr }
  | { readonly kind: 'mode_info'; readonly enabled: boolean; readonly modes: readonly CursorMode[] }
  | { readonly kind: 'mode_change'; readonly index: number }
  | { readonly kind: 'option_set'; readonly name: string; readonly value: string | number | boolean | null }
  | { readonly kind: 'busy_start' }
  | { readonly kind: 'busy_stop' }
  | { readonly kind: 'title'; readonly title: string }

export interface Batch {
  readonly events: readonly RedrawEvent[]
  readonly since_input_us: number | null
}
