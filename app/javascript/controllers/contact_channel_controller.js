import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="contact-channel"
// For phone-type channels the value is edited as a dial-code select + national
// number (combined like "+63 917 123 4567"); other types use a plain text input.
// The chosen editor is synced into the hidden `value` field submitted to the server.
export default class extends Controller {
  static targets = ["typeSelect", "phoneFields", "text", "dialCode", "number", "value"]
  static values = { phoneTypes: Array }

  connect() {
    this.collapse()
    this.applyType()
  }

  typeChanged() {
    this.applyType()
  }

  applyType() {
    const isPhone = this.isPhone()
    this.phoneFieldsTarget.hidden = !isPhone
    this.textTarget.hidden = isPhone
    this.sync()
  }

  sync() {
    if (this.isPhone()) {
      const number = this.numberTarget.value.trim()
      this.valueTarget.value = number ? `${this.dialCodeTarget.value} ${number}` : ""
    } else {
      this.valueTarget.value = this.textTarget.value
    }
  }

  isPhone() {
    return this.phoneTypesValue.includes(this.typeSelectTarget.value)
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
