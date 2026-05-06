import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  closeOnSuccess(event) {
    if (event.detail.success) {
      const sheetContent = this.element.closest("[data-controller~='ruby-ui--sheet-content']")
      if (sheetContent) sheetContent.remove()
    }
  }
}
