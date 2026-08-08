import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

const INTERACTIVE_SELECTOR = "a, button, input, select, textarea, label, [data-action], [role='button']"

export default class extends Controller {
  static values = { url: String }

  navigate(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
    if (window.getSelection().toString().length > 0) return

    const interactive = event.target.closest(INTERACTIVE_SELECTOR)
    if (interactive && interactive !== this.element) return

    Turbo.visit(this.urlValue)
  }
}
