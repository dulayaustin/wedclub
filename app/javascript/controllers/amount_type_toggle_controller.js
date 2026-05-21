import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="amount-type-toggle"
// When amount_type is "percentage": shows the Percentage field, makes Amount readonly,
// and live-computes Amount as percentage / 100 * the form's actual_cost.
// When "fixed": hides the Percentage field and restores Amount editability.
export default class extends Controller {
  static targets = ["amountType", "percentageField", "percentageInput", "amountValue"]

  connect() {
    this.toggle()
  }

  toggle() {
    const isPercentage = this.amountTypeTarget.value === "percentage"
    this.percentageFieldTarget.hidden = !isPercentage
    this.percentageInputTarget.disabled = !isPercentage
    this.amountValueTarget.readOnly = isPercentage
    this.amountValueTarget.setAttribute("aria-disabled", isPercentage)
    if (isPercentage) this.recompute()
  }

  recompute() {
    const pct = parseFloat(this.percentageInputTarget.value)
    const total = this.actualCost()
    if (isNaN(pct) || isNaN(total)) return
    this.amountValueTarget.value = ((pct / 100) * total).toFixed(2)
    this.amountValueTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  actualCost() {
    const form = this.element.closest("form")
    const input = form && form.querySelector('input[name$="[actual_cost]"]')
    return input ? parseFloat(input.value) || 0 : 0
  }
}
