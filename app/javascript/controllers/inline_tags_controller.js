import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { displayUrl: String }

  connect() {
    this.initialSelection = this.selection()
    document.addEventListener("pointerdown", this.handleOutsidePointerDown, true)
    requestAnimationFrame(() => this.element.querySelector("[data-slot='combobox-chip-input']")?.focus())
  }

  disconnect() {
    document.removeEventListener("pointerdown", this.handleOutsidePointerDown, true)
  }

  handleOutsidePointerDown = (event) => {
    if (this.element.contains(event.target)) return

    document.removeEventListener("pointerdown", this.handleOutsidePointerDown, true)
    if (this.selection() === this.initialSelection) {
      this.element.closest("turbo-frame").src = this.displayUrlValue
    } else {
      this.element.requestSubmit()
    }
  }

  selection() {
    return new FormData(this.element).getAll("guest[entourage_tag_ids][]").filter(Boolean).sort().join(",")
  }
}
