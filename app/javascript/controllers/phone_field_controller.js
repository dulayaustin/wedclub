import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="phone-field"
// Concatenates the dial-code select and the national number into the hidden
// combined field submitted to the server (e.g. "+63 917 123 4567").
export default class extends Controller {
  static targets = ["dialCode", "number", "combined"]

  connect() {
    this.combine()
    this.collapse()
  }

  combine() {
    const number = this.numberTarget.value.trim()
    this.combinedTarget.value = number ? `${this.dialCodeTarget.value} ${number}` : ""
  }

  // Show the full "+63 Philippines" label while the dropdown is open...
  expand() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.dataset.label
  }

  // ...and collapse to just the dial code (+63) in the selected preview.
  collapse() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.value
  }
}
