import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["template", "outlet"]

  connect() {
    this.dialog = this.element.closest("dialog")
    if (!this.dialog) return

    this.observer = new MutationObserver(() => this.sync())
    this.observer.observe(this.dialog, { attributes: true, attributeFilter: ["open"] })
    this.sync()
  }

  disconnect() {
    this.observer?.disconnect()
  }

  sync() {
    if (this.dialog.open) {
      if (this.outletTarget.childElementCount === 0) {
        this.outletTarget.replaceChildren(this.templateTarget.content.cloneNode(true))
      }
    } else {
      this.outletTarget.replaceChildren()
    }
  }
}
