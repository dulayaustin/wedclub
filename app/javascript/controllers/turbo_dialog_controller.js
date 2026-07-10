import { Controller } from "@hotwired/stimulus"

// Closes the portaled RubyUI dialog after a successful Turbo form submission.
// The dialog content is cloned into <body> by ruby-ui--dialog#open, so on success
// we walk up to that portaled root and remove it (mirrors turbo_sheet_controller).
export default class extends Controller {
  closeOnSuccess(event) {
    if (!event.detail.success) return

    const dialog = this.element.closest("[data-controller~='ruby-ui--dialog']")
    if (dialog) dialog.remove()
    document.body.classList.remove("overflow-hidden")
  }
}
