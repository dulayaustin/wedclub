import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  closeOnSuccess(event) {
    if (event.target !== this.element || !event.detail.success) return

    const sheetRoot = this.element.closest("[data-controller~='ruby-ui--sheet']")
    const sheet = sheetRoot && this.application.getControllerForElementAndIdentifier(sheetRoot, "ruby-ui--sheet")
    sheet?.dismiss()
  }
}
