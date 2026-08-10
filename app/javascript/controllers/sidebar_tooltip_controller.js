import { Controller } from "@hotwired/stimulus"

const TOOLTIP_OFFSET = 8

export default class extends Controller {
  connect() {
    this.repositionTooltip = this.repositionTooltip.bind(this)
    this.element.addEventListener("scroll", this.repositionTooltip, { passive: true })
  }

  disconnect() {
    this.element.removeEventListener("scroll", this.repositionTooltip)
  }

  anchor(event) {
    const button = event.target.closest("[data-sidebar=menu-button]")
    if (!button || button === this.anchoredButton) return

    this.anchoredButton = button
    this.repositionTooltip()
  }

  repositionTooltip() {
    if (!this.anchoredButton?.isConnected) return

    const tooltip = this.anchoredButton.parentElement?.querySelector("[data-sidebar=menu-tooltip]")
    if (!tooltip) return

    const bounds = this.anchoredButton.getBoundingClientRect()
    tooltip.style.left = `${bounds.right + TOOLTIP_OFFSET}px`
    tooltip.style.top = `${bounds.top + bounds.height / 2}px`
  }
}
