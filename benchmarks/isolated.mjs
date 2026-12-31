import { cpSync, existsSync, mkdirSync, mkdtempSync, realpathSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'

export const root = resolve(import.meta.dirname, '..')

export const createHome = () => {
  const folder = mkdtempSync(join(tmpdir(), 'darkmatter-bench-'))
  const installed = join(process.env.XDG_DATA_HOME ?? join(homedir(), '.local/share'), 'darkmatter')
  const data = join(folder, 'data/darkmatter')
  const config = join(folder, 'config')
  mkdirSync(data, { recursive: true })
  mkdirSync(config)
  symlinkSync(root, join(config, 'darkmatter'))
  const fonts = join(installed, '../fonts')
  if (existsSync(fonts)) symlinkSync(fonts, join(folder, 'data/fonts'))
  for (const name of ['lazy', 'mason', 'site']) {
    if (existsSync(join(installed, name))) symlinkSync(join(installed, name), join(data, name))
  }
  for (const name of ['extensions.json', 'lazy-lock.json']) {
    if (existsSync(join(installed, name))) cpSync(join(installed, name), join(data, name))
  }
  const env = {
    ...process.env,
    NVIM_APPNAME: 'darkmatter',
    XDG_CONFIG_HOME: config,
    XDG_DATA_HOME: join(folder, 'data'),
    XDG_STATE_HOME: join(folder, 'state'),
    XDG_CACHE_HOME: join(folder, 'cache'),
  }
  const trust = (project) => writeFileSync(join(data, 'trust.json'), JSON.stringify({ folders: [realpathSync(project)] }))
  return { folder, env, trust, remove: () => rmSync(folder, { recursive: true, force: true }) }
}

export const median = (values) => {
  const sorted = [...values].sort((a, b) => a - b)
  const middle = Math.floor(sorted.length / 2)
  return sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
}
