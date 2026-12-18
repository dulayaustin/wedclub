import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { delay: { type: Number, default: 1000 } }

  disconnect() {
    clearTimeout(this.timer)
  }

  save(event) {
    if (event?.type === "click" && !event.target.closest("button")) return

    this.cancelPendingSave()
    this.element.requestSubmit()
  }

  saveLater() {
    this.cancelPendingSave()
    this.timer = setTimeout(() => this.save(), this.delayValue)
  }

  commit(event) {
    event.target.blur()
  }

  savePending() {
    if (this.timer) this.save()
  }

  cancelPendingSave() {
    clearTimeout(this.timer)
    this.timer = null
  }
}
