import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["rows", "template"]
  static values = { placeholder: { type: String, default: "__INDEX__" } }

  add(event) {
    event.preventDefault()
    const placeholder = new RegExp(this.placeholderValue, "g")
    const html = this.templateTarget.innerHTML.replace(placeholder, new Date().getTime())
    this.rowsTarget.insertAdjacentHTML("beforeend", html)
  }

  remove(event) {
    event.preventDefault()
    const row = event.target.closest("[data-nested-form-target='row']")
    if (!row) return

    const destroyInput = row.querySelector("input[data-nested-form-target='destroy']")
    if (destroyInput && row.dataset.persisted === "true") {
      destroyInput.value = "1"
      row.classList.add("hidden")
    } else {
      row.remove()
    }
  }
}
