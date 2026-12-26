import { Controller } from "@hotwired/stimulus"

const HIGHLIGHT_NAME = "search-match"

export default class extends Controller {
  static targets = ["record"]
  static values = { query: String }

  connect() {
    if (!this.queryValue || !CSS.highlights) return

    this.highlight = new Highlight()
    CSS.highlights.set(HIGHLIGHT_NAME, this.highlight)
    this.refresh()
    this.observer = new MutationObserver(() => this.refresh())
    this.observer.observe(this.element, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer?.disconnect()
    if (this.highlight && CSS.highlights.get(HIGHLIGHT_NAME) === this.highlight) {
      CSS.highlights.delete(HIGHLIGHT_NAME)
    }
  }

  refresh() {
    this.highlight.clear()
    this.recordTargets.forEach((record) => {
      this.textSequences(record).forEach((textNodes) => this.highlightMatches(textNodes))
    })
  }

  textSequences(record) {
    const [leading, ...trailing] = [...record.querySelectorAll("[data-search-text]")]
      .map((element) => element.firstChild)
      .filter(Boolean)
    if (!leading) return []

    return trailing.length ? trailing.map((textNode) => [leading, textNode]) : [[leading]]
  }

  highlightMatches(textNodes) {
    const text = textNodes.map((textNode) => textNode.data).join(" ")

    for (const match of text.matchAll(this.queryPattern)) {
      this.highlightSpan(textNodes, match.index, match.index + match[0].length)
    }
  }

  highlightSpan(textNodes, matchStart, matchEnd) {
    let nodeStart = 0

    textNodes.forEach((textNode) => {
      const start = Math.max(matchStart - nodeStart, 0)
      const end = Math.min(matchEnd - nodeStart, textNode.length)

      if (start < end) {
        const range = new Range()
        range.setStart(textNode, start)
        range.setEnd(textNode, end)
        this.highlight.add(range)
      }

      nodeStart += textNode.length + 1
    })
  }

  get queryPattern() {
    return new RegExp(this.queryValue.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), "giu")
  }
}
