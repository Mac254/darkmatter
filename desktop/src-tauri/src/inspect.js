(() => {
  if (window.top !== window || window.__darkmatterInspect) return
  window.__darkmatterInspect = true

  const origin = location.origin

  const fromAttribute = (element) => {
    const joined = element.getAttribute('data-insp-path') || element.getAttribute('data-v-inspector')
    if (joined) {
      const match = /^(.*?):(\d+)(?::(\d+))?$/.exec(joined)
      if (match) return { file: match[1], line: Number(match[2]), column: Number(match[3] || 1) }
    }
    const file = element.getAttribute('data-inspector-relative-path')
    if (file) {
      return {
        file,
        line: Number(element.getAttribute('data-inspector-line') || 1),
        column: Number(element.getAttribute('data-inspector-column') || 1),
      }
    }
    return null
  }

  const fromSvelte = (element) => {
    const loc = element.__svelte_meta && element.__svelte_meta.loc
    return loc && loc.file ? { file: loc.file, line: loc.line || 1, column: (loc.column || 0) + 1 } : null
  }

  const digits = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'

  const decodeSegment = (text) => {
    const values = []
    let value = 0
    let shift = 0
    for (const character of text) {
      const digit = digits.indexOf(character)
      if (digit < 0) return null
      value += (digit & 31) << shift
      if (digit & 32) {
        shift += 5
        continue
      }
      values.push(value & 1 ? -(value >> 1) : value >> 1)
      value = 0
      shift = 0
    }
    return values
  }

  const maps = new Map()

  const loadMap = async (moduleUrl) => {
    const response = await fetch(moduleUrl, { cache: 'force-cache' })
    const code = await response.text()
    const match = /\/\/[#@]\s*sourceMappingURL=(\S+)\s*$/.exec(code)
    if (!match) return null
    const reference = match[1]
    const json = reference.startsWith('data:')
      ? JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(reference.slice(reference.indexOf(',') + 1)), (character) => character.charCodeAt(0))))
      : await (await fetch(new URL(reference, moduleUrl))).json()
    return { json, lines: json.mappings.split(';') }
  }

  const mapFor = (moduleUrl) => {
    if (!maps.has(moduleUrl)) maps.set(moduleUrl, loadMap(moduleUrl).catch(() => null))
    return maps.get(moduleUrl)
  }

  const original = async (source) => {
    if (!source.url) return source
    const map = await mapFor(source.url)
    if (!map || source.line > map.lines.length) return source
    let sourceIndex = 0
    let line = 0
    let column = 0
    let best = null
    for (let index = 0; index < source.line; index += 1) {
      let generated = 0
      for (const text of map.lines[index].split(',')) {
        if (!text) continue
        const values = decodeSegment(text)
        if (!values) return source
        generated += values[0]
        if (values.length < 4) continue
        sourceIndex += values[1]
        line += values[2]
        column += values[3]
        if (index === source.line - 1 && generated <= source.column - 1) best = { sourceIndex, line, column }
      }
    }
    if (!best) return source
    const root = map.json.sourceRoot || ''
    const name = map.json.sources[best.sourceIndex]
    if (!name) return source
    const resolved = name.startsWith('/') ? root + name : decodeURIComponent(new URL(root + name, source.url).pathname)
    return { file: resolved, line: best.line + 1, column: best.column + 1 }
  }

  const fromStack = (stack) => {
    if (typeof stack !== 'string') return null
    for (const match of stack.matchAll(/(https?:\/\/[^\s)]+?):(\d+):(\d+)/g)) {
      let url
      try {
        url = new URL(match[1])
      } catch {
        continue
      }
      if (url.origin !== origin) continue
      if (/\/(node_modules|\.vite|@vite|@react-refresh|@id)\//.test(url.pathname)) continue
      return { file: decodeURIComponent(url.pathname), line: Number(match[2]), column: Number(match[3]), url: url.href }
    }
    return null
  }

  const fiberOf = (element) => {
    for (const key of Object.keys(element)) {
      if (key.startsWith('__reactFiber$') || key.startsWith('__reactInternalInstance$')) return element[key]
    }
    return null
  }

  const fromReact = (element) => {
    for (let fiber = fiberOf(element); fiber; fiber = fiber.return) {
      const source = fiber._debugSource
      if (source && source.fileName) {
        return { file: source.fileName, line: source.lineNumber || 1, column: source.columnNumber || 1 }
      }
      const stack = fiber._debugStack && fiber._debugStack.stack
      const found = fromStack(stack)
      if (found) return found
    }
    return null
  }

  const fromVue = (element) => {
    for (let instance = element.__vueParentComponent; instance; instance = instance.parent) {
      if (instance.type && instance.type.__file) return { file: instance.type.__file, line: 1, column: 1 }
    }
    return null
  }

  const nameOf = (element, source) => {
    const fiber = fiberOf(element)
    for (let node = fiber; node; node = node.return) {
      const type = node.type
      if (typeof type === 'function' && (type.displayName || type.name)) return type.displayName || type.name
    }
    const vue = element.__vueParentComponent
    if (vue && vue.type && (vue.type.name || vue.type.__name)) return vue.type.name || vue.type.__name
    return source.file.split('/').pop()
  }

  const find = (start) => {
    for (let element = start; element && element !== document.documentElement; element = element.parentElement) {
      const source = fromAttribute(element) || fromSvelte(element) || fromReact(element) || fromVue(element)
      if (source) return { element, source }
    }
    return null
  }

  const box = document.createElement('div')
  const label = document.createElement('div')
  Object.assign(box.style, {
    position: 'fixed',
    zIndex: '2147483647',
    pointerEvents: 'none',
    border: '2px solid #7aa2f7',
    background: 'rgb(122 162 247 / 0.12)',
    borderRadius: '3px',
    display: 'none',
  })
  Object.assign(label.style, {
    position: 'absolute',
    left: '-2px',
    bottom: '100%',
    marginBottom: '4px',
    padding: '2px 6px',
    borderRadius: '3px',
    background: '#1a1b26',
    color: '#c0caf5',
    font: '12px/1.4 ui-monospace, monospace',
    whiteSpace: 'nowrap',
  })
  box.append(label)

  let active = false
  let current = null

  const hide = () => {
    box.style.display = 'none'
    current = null
  }

  const show = (target) => {
    const found = find(target)
    if (!found) return hide()
    current = found
    const rect = found.element.getBoundingClientRect()
    if (!box.isConnected) document.documentElement.append(box)
    Object.assign(box.style, {
      display: 'block',
      left: `${rect.left}px`,
      top: `${rect.top}px`,
      width: `${rect.width}px`,
      height: `${rect.height}px`,
    })
    label.style.bottom = rect.top < 24 ? 'auto' : '100%'
    label.style.top = rect.top < 24 ? '100%' : 'auto'
    const name = nameOf(found.element, found.source)
    const describe = (source) => `${name} · ${source.file.split('/').slice(-2).join('/')}:${source.line}`
    label.textContent = describe(found.source)
    void original(found.source).then((source) => {
      found.source = source
      if (current === found) label.textContent = describe(source)
    })
  }

  let pointer = null

  addEventListener(
    'pointermove',
    (event) => {
      pointer = event.target
      active = event.altKey
      if (active) show(event.target)
      else if (current) hide()
    },
    true,
  )

  addEventListener('keydown', (event) => {
    if (event.key === 'Alt' && pointer) {
      active = true
      show(pointer)
    }
  })

  addEventListener('keyup', (event) => {
    if (event.key === 'Alt') {
      active = false
      hide()
    }
  })

  addEventListener('blur', hide)

  addEventListener(
    'click',
    (event) => {
      if (!event.altKey) return
      const found = current || find(event.target)
      if (!found) return
      event.preventDefault()
      event.stopImmediatePropagation()
      hide()
      void original(found.source).then((source) => {
        const query = new URLSearchParams({ file: source.file, line: String(source.line), column: String(source.column) })
        location.href = `darkmatter-pick://open?${query}`
      })
    },
    true,
  )
})()
