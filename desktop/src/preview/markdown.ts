import katex from '@vscode/markdown-it-katex'
import hljs from 'highlight.js/lib/common'
import MarkdownIt from 'markdown-it'

const escapeHtml = (text: string) =>
  text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;')

export const slug = (text: string) =>
  text
    .toLowerCase()
    .trim()
    .replace(/[^\p{Letter}\p{Number}\s-]/gu, '')
    .replace(/\s+/g, '-')

const highlight = (code: string, language: string) => {
  if (language === 'mermaid') return `<pre class="mermaid-source" data-mermaid>${escapeHtml(code)}</pre>`
  const known = language && hljs.getLanguage(language)
  const body = known ? hljs.highlight(code, { language, ignoreIllegals: true }).value : escapeHtml(code)
  return `<pre class="code"><code class="hljs">${body}</code></pre>`
}

const createRenderer = () => {
  const markdown = new MarkdownIt({ html: false, linkify: true, typographer: true, highlight })
  markdown.use(katex, { throwOnError: false })
  markdown.core.ruler.push('darkmatter_lines', (state) => {
    const used = new Map<string, number>()
    for (const [index, token] of state.tokens.entries()) {
      if (token.map && token.nesting !== -1 && token.level === 0) token.attrSet('data-line', String(token.map[0] + 1))
      if (token.type !== 'heading_open') continue
      const text = state.tokens[index + 1]?.content ?? ''
      const base = slug(text) || 'section'
      const count = used.get(base) ?? 0
      used.set(base, count + 1)
      token.attrSet('id', count === 0 ? base : `${base}-${count}`)
    }
  })
  const fence = markdown.renderer.rules.fence
  markdown.renderer.rules.fence = (tokens, index, options, env, self) => {
    const rendered = fence?.(tokens, index, options, env, self) ?? ''
    const line = tokens[index]?.attrGet('data-line')
    return line ? rendered.replace('<pre ', `<pre data-line="${line}" `) : rendered
  }
  return markdown
}

let renderer: ReturnType<typeof createRenderer> | undefined

export const renderMarkdown = (text: string) => {
  renderer ??= createRenderer()
  return renderer.render(text)
}
