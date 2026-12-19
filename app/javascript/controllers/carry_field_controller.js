import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["carried"]
  static values = { sourceId: String }

  carry() {
    const source = document.getElementById(this.sourceIdValue)
    const editable = Boolean(source) && !source.disabled

    this.carriedTarget.disabled = !editable
    if (editable) this.carriedTarget.value = source.value
  }
}
