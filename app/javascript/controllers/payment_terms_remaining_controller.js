import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="payment-terms-remaining"
// Live-updates a "Remaining" figure = base (actual cost minus sibling terms)
// minus the amount currently entered in the form. Reacts to the amount input,
// which amount-type-toggle also updates and dispatches "input" on for
// percentage terms, so a single listener covers both fixed and percentage entry.
export default class extends Controller {
  static targets = ["output", "amount"]

  static values = {
    base:      Number,
    symbol:    String,
    precision: Number,
    separator: String,
    delimiter: String
  }

  connect() {
    this.recompute()
  }

  recompute() {
    const amount = parseFloat(this.amountTarget.value) || 0
    const remaining = this.baseValue - amount
    this.outputTarget.textContent = "Remaining: " + this.format(remaining)
    this.outputTarget.classList.remove("text-red-600", "text-amber-600", "text-green-600")
    this.outputTarget.classList.add(this.colorClass(remaining))
  }

  // Mirrors the Ruby PaymentTermsRemaining#remaining_color_class helper: red when
  // over-allocated, amber when budget remains, green when exactly met.
  colorClass(value) {
    if (value < 0) return "text-red-600"
    if (value > 0) return "text-amber-600"
    return "text-green-600"
  }

  // Mirrors Rails number_to_currency using the passed spec so the live figure
  // matches the server-rendered format_currency for every supported currency.
  format(value) {
    const negative = value < 0
    const abs = Math.abs(value).toFixed(this.precisionValue)
    const [int, frac] = abs.split(".")
    const grouped = int.replace(/\B(?=(\d{3})+(?!\d))/g, this.delimiterValue)
    const number = frac ? grouped + this.separatorValue + frac : grouped
    return (negative ? "-" : "") + this.symbolValue + number
  }
}
