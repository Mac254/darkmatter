import { invoke } from '@tauri-apps/api/core'

let enabled = false

export const enableTrace = (on: boolean) => {
  enabled = on
}

export const trace = (message: string) => {
  if (enabled) void invoke('trace', { message })
}
