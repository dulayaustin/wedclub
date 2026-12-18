import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "toggle", "lockedIcon", "unlockedIcon"]
  static values = { name: String }

  toggle() {
    const unlocking = this.inputTarget.disabled

    this.inputTarget.disabled = !unlocking
    this.lockedIconTarget.classList.toggle("hidden", unlocking)
    this.unlockedIconTarget.classList.toggle("hidden", !unlocking)
    this.toggleTarget.setAttribute("aria-label", `${unlocking ? "Lock" : "Unlock"} ${this.nameValue}`)
    this.toggleTarget.setAttribute("aria-pressed", String(unlocking))

    if (unlocking) {
      this.inputTarget.focus()
      this.inputTarget.select()
    }
  }
}
