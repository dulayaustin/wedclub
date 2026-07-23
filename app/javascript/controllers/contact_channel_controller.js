import { Controller } from "@hotwired/stimulus"

// Phone-type channels edit their value as a dial code + number; other types use a
// plain text input. The active editor syncs into the hidden `value` field.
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

  // Full "+63 Philippines" label when open; just "+63" when collapsed.
  expand() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.dataset.label
  }

  collapse() {
    for (const option of this.dialCodeTarget.options) option.textContent = option.value
  }
}
