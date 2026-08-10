import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["content"]

  open() {
    if (this.injectedContent?.isConnected) return

    document.body.insertAdjacentHTML("beforeend", this.contentTarget.innerHTML)
    this.injectedContent = document.body.lastElementChild
  }
}
