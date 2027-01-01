import { spawn } from 'node:child_process'
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { median, root } from './isolated.mjs'

const wait = (ms) => new Promise((done) => setTimeout(done, ms))
const port = 9339
const display = ':217'

const processes = () =>
  readdirSync('/proc').filter((name) => /^\d+$/.test(name)).flatMap((pid) => {
    try {
      const stat = readFileSync(`/proc/${pid}/stat`, 'utf8')
      const fields = stat.slice(stat.lastIndexOf(')') + 2).split(' ')
      const marked = readFileSync(`/proc/${pid}/environ`, 'utf8').includes('DARKMATTER_BENCH=1')
      return [{ pid: +pid, state: fields[0], parent: +fields[1], marked }]
    } catch {
      return []
    }
  })

const family = (pid) => {
  const all = processes()
  const found = new Set(all.filter((item) => item.marked && item.pid !== process.pid).map((item) => item.pid))
  found.add(pid)
  for (let size = 0; size !== found.size; ) {
    size = found.size
    for (const item of all) if (found.has(item.parent)) found.add(item.pid)
  }
  return all.filter((item) => found.has(item.pid) && item.state !== 'Z')
}

const memory = (items) =>
  items.reduce((total, { pid }) => {
    try {
      return total + +/^Pss:\s+(\d+)/m.exec(readFileSync(`/proc/${pid}/smaps_rollup`, 'utf8'))[1] / 1024
    } catch {
      return total
    }
  }, 0)

const send = (items, name) => items.forEach((item) => { try { process.kill(item.pid, name) } catch { return } })

const settle = async (pid, ms) => {
  for (let spent = 0; spent < ms && family(pid).length; spent += 100) await wait(100)
  return family(pid)
}

const stop = async (pid) => {
  send([{ pid }], 'SIGTERM')
  const left = await settle(pid, 15000)
  if (left.length === 0) return
  send(left, 'SIGTERM')
  send(await settle(pid, 3000), 'SIGKILL')
  await wait(500)
}

const workbench = async (began) => {
  while (Date.now() - began < 30000) {
    try {
      const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json()
      const page = pages.find((item) => item.type === 'page' && item.url.includes('workbench'))
      const socket = new WebSocket(page.webSocketDebuggerUrl)
      await new Promise((done, fail) => { socket.onopen = done; socket.onerror = fail })
      const expression = `JSON.stringify({ origin: performance.timeOrigin, lines: document.querySelectorAll('.view-line').length, marks: performance.getEntriesByType('mark').filter((mark) => /didStartWorkbench|didRestoreEditors/.test(mark.name)).map((mark) => mark.startTime) })`
      const value = await new Promise((done) => {
        socket.onmessage = ({ data }) => done(JSON.parse(data).result.result.value)
        socket.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: { returnByValue: true, expression } }))
      })
      socket.close()
      const { origin, lines, marks } = JSON.parse(value)
      if (lines > 5 && marks.length) return origin + Math.max(...marks) - began
    } catch {
      await wait(50)
    }
    await wait(50)
  }
  throw new Error('VS Code did not open')
}

const editors = (home, project, file) => {
  const ready = join(home.folder, 'ready')
  const env = { ...home.env, DARKMATTER_BENCH: '1', DISPLAY: display, XDG_SESSION_TYPE: 'x11', LIBGL_ALWAYS_SOFTWARE: '1' }
  delete env.WAYLAND_DISPLAY
  const hook = `lua vim.api.nvim_create_autocmd('User', { pattern = 'VeryLazy', callback = function() vim.schedule(function() vim.cmd.redraw() local now = vim.uv.clock_gettime('realtime') vim.fn.writefile({ string.format('%.3f', now.sec * 1000 + now.nsec / 1e6) }, '${ready}.tmp') vim.uv.fs_rename('${ready}.tmp', '${ready}') end) end })`
  const code = (id, extensions) => {
    const user = join(home.folder, id)
    mkdirSync(join(user, 'User'), { recursive: true })
    writeFileSync(join(user, 'User/settings.json'), JSON.stringify({ 'editor.cursorBlinking': 'solid', 'workbench.startupEditor': 'none' }))
    return {
      start: () => spawn('/usr/share/code/code', ['--user-data-dir', user, '--extensions-dir', extensions, '--ozone-platform=x11', '--disable-workspace-trust', '--skip-welcome', '--skip-release-notes', '--disable-updates', '--disable-telemetry', `--remote-debugging-port=${port}`, project, file], { env, detached: true, stdio: 'ignore' }),
      opened: workbench,
    }
  }
  const empty = join(home.folder, 'no-extensions')
  mkdirSync(empty, { recursive: true })
  return {
    darkmatter: {
      start: () => {
        rmSync(ready, { force: true })
        return spawn(join(root, 'bin/darkmatter'), ['--gui', '-n', '-i', 'NONE', '--cmd', hook, file], { cwd: project, env, detached: true, stdio: 'ignore' })
      },
      opened: async (began) => {
        while (!existsSync(ready)) {
          if (Date.now() - began > 30000) throw new Error('Darkmatter did not open')
          await wait(5)
        }
        return +readFileSync(ready, 'utf8') - began
      },
    },
    vscode: code('code-plain', empty),
    vscodeExtensions: code('code-extensions', join(homedir(), '.vscode/extensions')),
  }
}

export const measureEditors = async (home, project, file, only) => {
  const screen = spawn('Xvfb', [display, '-screen', '0', '1900x1000x24'], { stdio: 'ignore' })
  await wait(800)
  const result = {}
  try {
    for (const [id, editor] of Object.entries(editors(home, project, file)).filter(([name]) => !only || name === only)) {
      const open = []
      for (let run = 0; run < 6; run += 1) {
        const began = Date.now()
        const child = editor.start()
        try {
          open.push(Math.round(await editor.opened(began)))
          if (run === 5) {
            await wait(25000)
            const all = family(child.pid)
            result[id] = { open: open.slice(1), median: median(open.slice(1)), memory: Math.round(memory(all)), processes: all.length }
          }
        } finally {
          await stop(child.pid)
        }
      }
      console.log(id, JSON.stringify(result[id]))
    }
  } finally {
    screen.kill()
  }
  return result
}
