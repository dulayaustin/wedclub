import { Controller } from "@hotwired/stimulus"

const ENTER_CLASSES = ["motion-safe:animate-in", "fade-in-0", "slide-in-from-top-2", "duration-500"]
const EXIT_CLASSES = ["motion-safe:animate-out", "fade-out-0", "slide-out-to-top-2", "duration-200", "fill-mode-forwards"]

export default class extends Controller {
  static targets = ["rows", "template"]
  static values = { placeholder: { type: String, default: "__INDEX__" } }

  add(event) {
    event.preventDefault()
    const placeholder = new RegExp(this.placeholderValue, "g")
    const html = this.templateTarget.innerHTML.replace(placeholder, new Date().getTime())
    this.rowsTarget.insertAdjacentHTML("beforeend", html)

    const row = this.rowsTarget.lastElementChild
    if (!row) return

    row.classList.add(...ENTER_CLASSES)
    this.#whenAnimated(row, () => row.classList.remove(...ENTER_CLASSES))
  }

  remove(event) {
    event.preventDefault()
    const row = event.target.closest("[data-nested-form-target='row']")
    if (!row) return

    const destroyInput = row.querySelector("input[data-nested-form-target='destroy']")
    const persisted = destroyInput && row.dataset.persisted === "true"
    if (destroyInput) destroyInput.value = "1"

    row.classList.add(...EXIT_CLASSES)
    this.#whenAnimated(row, () => {
      if (persisted) {
        row.classList.remove(...EXIT_CLASSES)
        row.classList.add("hidden")
      } else {
        row.remove()
      }
    })
  }

  #whenAnimated(element, callback) {
    const duration = getComputedStyle(element).animationDuration
    if (!duration || parseFloat(duration) === 0) {
      callback()
      return
    }
    element.addEventListener("animationend", callback, { once: true })
  }
}
