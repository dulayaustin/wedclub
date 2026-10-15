import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["role", "field", "input", "eventSection"]

  connect() {
    this.toggle()
  }

  toggle() {
    const coordinator = this.roleTargets.some((radio) => radio.checked && radio.value === "coordinator")
    this.fieldTarget.hidden = !coordinator
    this.inputTarget.disabled = !coordinator
    this.inputTarget.required = coordinator
    this.eventSectionTarget.hidden = coordinator
    this.eventSectionTarget.querySelectorAll("input").forEach((input) => { input.disabled = coordinator })
  }
}
