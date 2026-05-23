import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="payment-terms-remaining"
// Shows live "actual_cost - sum(payment term amounts)" inside the Payment Terms
// section. Recomputes on any input within the section, on actual_cost edits, and
// after row add/remove clicks.
export default class extends Controller {
  static targets = ["value", "container"]
  static values = { currency: { type: String, default: "PHP" } }

  connect() {
    this.actualCostInput = this.findActualCostInput()
    if (this.actualCostInput) {
      this.boundRecompute = () => this.recompute()
      this.actualCostInput.addEventListener("input", this.boundRecompute)
    }
    this.recompute()
  }

  disconnect() {
    if (this.actualCostInput && this.boundRecompute) {
      this.actualCostInput.removeEventListener("input", this.boundRecompute)
    }
  }

  scheduleRecompute() {
    requestAnimationFrame(() => this.recompute())
  }

  recompute() {
    const actualCost = this.actualCost()
    let allocated = 0
    this.element.querySelectorAll('input[name$="[amount_value]"]').forEach((input) => {
      const row = input.closest("[data-nested-form-target='row']")
      if (!row || row.hidden || row.classList.contains("hidden")) return
      const destroyInput = row.querySelector("input[data-nested-form-target='destroy']")
      if (destroyInput && destroyInput.value === "1") return
      const value = parseFloat(input.value)
      if (!isNaN(value)) allocated += value
    })

    const remaining = actualCost - allocated
    this.valueTarget.textContent = this.formatCurrency(remaining)
    if (this.hasContainerTarget) {
      const c = this.containerTarget.classList
      c.remove("text-red-600", "text-green-600", "text-muted-foreground")
      if (remaining < 0)      c.add("text-red-600")
      else if (remaining > 0) c.add("text-green-600")
      else                    c.add("text-muted-foreground")
    }
  }

  actualCost() {
    return this.actualCostInput ? parseFloat(this.actualCostInput.value) || 0 : 0
  }

  findActualCostInput() {
    const form = this.element.closest("form")
    return form ? form.querySelector('input[name$="[actual_cost]"]') : null
  }

  formatCurrency(value) {
    return new Intl.NumberFormat(undefined, {
      style: "currency",
      currency: this.currencyValue
    }).format(value)
  }
}
