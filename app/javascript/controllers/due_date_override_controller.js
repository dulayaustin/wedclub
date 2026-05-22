import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="due-date-override"
// Toggles the due-date input between readonly/disabled (auto-computed) and
// editable (custom override). When in auto mode, mirrors the Ruby
// PaymentTerm#computed_due_date algorithm in JS so the displayed date stays in
// sync with the offset/anchor fields without a round-trip to the server.
export default class extends Controller {
  static targets = [
    "checkbox",
    "input",
    "offsetValue",
    "offsetUnit",
    "offsetDirection",
    "anchor",
    "autoFields"
  ]

  static values = {
    eventDate:         String,
    bookedDate:        String,
    bookedAtInputName: String
  }

  connect() {
    this.bookedAtInput = this.findBookedAtInput()
    if (this.bookedAtInput) {
      this.boundRecompute = () => this.recompute()
      this.bookedAtInput.addEventListener("input", this.boundRecompute)
      this.bookedAtInput.addEventListener("change", this.boundRecompute)
    }
    this.syncAutoFieldsVisibility()
    this.recompute()
  }

  disconnect() {
    if (this.bookedAtInput && this.boundRecompute) {
      this.bookedAtInput.removeEventListener("input", this.boundRecompute)
      this.bookedAtInput.removeEventListener("change", this.boundRecompute)
    }
  }

  toggle() {
    const on = this.checkboxTarget.checked
    this.inputTarget.disabled = !on
    this.inputTarget.readOnly = !on
    this.syncAutoFieldsVisibility()
    if (on) {
      this.inputTarget.focus()
    } else {
      this.recompute()
    }
  }

  syncAutoFieldsVisibility() {
    if (!this.hasAutoFieldsTarget) return
    this.autoFieldsTarget.hidden = this.checkboxTarget.checked
  }

  recompute() {
    if (this.checkboxTarget.checked) return
    this.inputTarget.value = this.computeDueDate() || ""
  }

  computeDueDate() {
    const anchorDate = this.anchorDate()
    if (!anchorDate) return null

    const offset = parseInt(this.offsetValueTarget.value, 10)
    if (isNaN(offset)) return null

    const unit      = this.offsetUnitTarget.value
    const direction = this.offsetDirectionTarget.value
    const sign      = direction === "before" ? -1 : 1

    const date = this.parseISO(anchorDate)
    if (!date) return null

    if (unit === "days") {
      date.setDate(date.getDate() + sign * offset)
    } else if (unit === "weeks") {
      date.setDate(date.getDate() + sign * offset * 7)
    } else if (unit === "months") {
      return this.formatISO(this.addMonths(date, sign * offset))
    } else {
      return null
    }

    return this.formatISO(date)
  }

  // Clamp to the last day of the target month so 2026-01-31 + 1 month yields
  // 2026-02-28, matching ActiveSupport's Duration#since semantics.
  addMonths(date, n) {
    const targetMonthIndex = date.getMonth() + n
    const targetYear  = date.getFullYear() + Math.floor(targetMonthIndex / 12)
    const targetMonth = ((targetMonthIndex % 12) + 12) % 12
    const lastDay     = new Date(targetYear, targetMonth + 1, 0).getDate()
    return new Date(targetYear, targetMonth, Math.min(date.getDate(), lastDay))
  }

  anchorDate() {
    const anchor = this.anchorTarget.value
    if (anchor === "event_date") return this.eventDateValue || null
    if (anchor === "booked_date") {
      const live = this.bookedAtInput && this.bookedAtInput.value
      return live || this.bookedDateValue || null
    }
    return null
  }

  findBookedAtInput() {
    const name = this.bookedAtInputNameValue
    if (!name) return null
    const form = this.element.closest("form")
    return form ? form.querySelector(`input[name="${name}"]`) : null
  }

  parseISO(value) {
    // Accepts "YYYY-MM-DD" or an ISO datetime; construct in local time so day
    // arithmetic doesn't drift across DST or UTC boundaries.
    const match = String(value).match(/^(\d{4})-(\d{2})-(\d{2})/)
    if (!match) return null
    return new Date(parseInt(match[1], 10), parseInt(match[2], 10) - 1, parseInt(match[3], 10))
  }

  formatISO(date) {
    const pad = (n) => String(n).padStart(2, "0")
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
  }
}
