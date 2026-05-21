import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="due-date-override"
// Toggles the due-date input between readonly/disabled (auto-computed)
// and editable (custom override). A sibling hidden field with the same name
// submits an empty value when the input is disabled, clearing any persisted override.
export default class extends Controller {
  static targets = ["checkbox", "input"]

  toggle() {
    const on = this.checkboxTarget.checked
    this.inputTarget.disabled = !on
    this.inputTarget.readOnly = !on
    if (on) {
      this.inputTarget.focus()
    }
  }
}
