import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["viewer", "fallback"]

  connect() {
    if (navigator.pdfViewerEnabled === false) this.showFallback()
  }

  viewerFailed() {
    this.showFallback()
  }

  showFallback() {
    if (!this.hasViewerTarget || !this.hasFallbackTarget) return
    if (!this.fallbackTarget.classList.contains("hidden")) return

    this.viewerTarget.removeAttribute("src")
    this.viewerTarget.classList.add("hidden")
    this.fallbackTarget.classList.remove("hidden")
  }
}
