const cache = new Map<string, string>()
let loading: Promise<typeof import('mermaid').default> | undefined
let configured = ''
let counter = 0

const load = () => {
  loading ??= import('mermaid').then((module) => module.default)
  return loading
}

export const renderDiagrams = async (root: HTMLElement, dark: boolean) => {
  const blocks = [...root.querySelectorAll<HTMLElement>('[data-mermaid]')]
  if (blocks.length === 0) return
  const mermaid = await load()
  const theme = dark ? 'dark' : 'default'
  if (configured !== theme) {
    mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme, fontFamily: 'inherit' })
    configured = theme
  }
  for (const block of blocks) {
    if (!block.isConnected) continue
    const source = block.textContent ?? ''
    const key = `${theme}\u0000${source}`
    let svg = cache.get(key)
    if (svg === undefined) {
      try {
        counter += 1
        svg = (await mermaid.render(`darkmatter-diagram-${counter}`, source)).svg
      } catch (reason) {
        block.classList.add('diagram-error')
        block.title = reason instanceof Error ? reason.message : String(reason)
        continue
      }
      if (cache.size > 64) cache.clear()
      cache.set(key, svg)
    }
    if (!block.isConnected) continue
    const figure = document.createElement('figure')
    figure.className = 'diagram'
    figure.dataset.line = block.dataset.line ?? ''
    figure.innerHTML = svg
    block.replaceWith(figure)
  }
}
