import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["output"]

  show(event) {
    const item = event.target.closest("[data-shown-time]")
    if (!item || !this.hasOutputTarget) return

    this.outputTarget.textContent = item.dataset.shownTime
  }
}
