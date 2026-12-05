import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { displayUrl: String }

  connect() {
    this.initialSelection = this.selection()
    this.finished = false
    document.addEventListener("click", this.handleOutsideClick, true)
    this.element.addEventListener("focusout", this.handleFocusOut)
    this.element.addEventListener("keydown", this.handleKeydown)
    this.element.addEventListener("submit", this.handleSubmit)
    this.element.addEventListener("turbo:submit-end", this.handleSubmitEnd)
    requestAnimationFrame(() => this.element.querySelector("[data-slot='combobox-chip-input']")?.focus())
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick, true)
    this.element.removeEventListener("focusout", this.handleFocusOut)
    this.element.removeEventListener("keydown", this.handleKeydown)
    this.element.removeEventListener("submit", this.handleSubmit)
    this.element.removeEventListener("turbo:submit-end", this.handleSubmitEnd)
  }

  handleOutsideClick = (event) => {
    if (!this.element.contains(event.target)) this.finish()
  }

  handleFocusOut = (event) => {
    if (event.relatedTarget && !this.element.contains(event.relatedTarget)) this.finish()
  }

  handleKeydown = (event) => {
    if (event.key === "Escape" && !event.defaultPrevented) this.finish()
  }

  handleSubmit = () => {
    this.finished = true
  }

  handleSubmitEnd = (event) => {
    if (!event.detail.success) this.finished = false
  }

  finish() {
    if (this.finished) return

    this.finished = true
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
