import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="booked-at-toggle"
// Shows/hides the booked_at field row when status changes.
// Disables the input while hidden so it's not submitted, preserving the existing booked_at value.
export default class extends Controller {
  static targets = ["statusInput", "field"]

  update() {
    const isBooked = this.statusInputTarget.value === "booked"
    this.fieldTarget.hidden = !isBooked
    const input = this.fieldTarget.querySelector("input[name$='[booked_at]']")
    if (!input) return

    input.disabled = !isBooked
    if (isBooked && !input.value) {
      const now = new Date()
      const pad = (n) => String(n).padStart(2, "0")
      input.value = `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`
    }
  }
}
