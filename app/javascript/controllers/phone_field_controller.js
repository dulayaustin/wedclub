import { Controller } from "@hotwired/stimulus"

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

  // Full "+63 Philippines" label when open; just "+63" when collapsed.
  expand() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.dataset.label
  }

  collapse() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.value
  }
}
