import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="password-visibility"
// Toggles a password input between masked and plain text, swapping the
// eye / eye-slash icons and keeping the button's aria state in sync.
export default class extends Controller {
  static targets = ["input", "toggle", "showIcon", "hideIcon"]

  toggle() {
    const reveal = this.inputTarget.type === "password"

    this.inputTarget.type = reveal ? "text" : "password"
    this.showIconTarget.classList.toggle("hidden", reveal)
    this.hideIconTarget.classList.toggle("hidden", !reveal)
    this.toggleTarget.setAttribute("aria-label", reveal ? "Hide password" : "Show password")
    this.toggleTarget.setAttribute("aria-pressed", String(reveal))
  }
}
