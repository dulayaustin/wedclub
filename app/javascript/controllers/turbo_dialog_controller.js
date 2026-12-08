import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  closeOnSuccess(event) {
    if (event.target !== this.element || !event.detail.success) return

    const dialogRoot = this.element.closest("[data-controller~='ruby-ui--dialog']")
    const dialog = dialogRoot && this.application.getControllerForElementAndIdentifier(dialogRoot, "ruby-ui--dialog")
    dialog?.dismiss()
  }
}
