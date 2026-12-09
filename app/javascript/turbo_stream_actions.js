import { Turbo } from "@hotwired/turbo-rails"

Turbo.StreamActions.redirect = function () {
  Turbo.visit(this.getAttribute("url"))
}

const isOpenDialog = (element) => element instanceof HTMLDialogElement && element.open
const holdsOpenDialog = (element) => element instanceof Element && element.querySelector("dialog[open]") !== null
const OVERLAY_ROOT_SELECTOR = [
  "[data-controller~='ruby-ui--dialog']",
  "[data-controller~='ruby-ui--alert-dialog']",
  "[data-controller~='ruby-ui--sheet']",
  "[data-controller~='ruby-ui--dropdown-menu']",
  "[data-controller~='ruby-ui--popover']",
  "[data-slot='dropdown-menu-content']",
  "[data-slot='popover-content']"
].join(", ")

const heldMorphs = new Map()

const holdMorph = (element, newElement) => {
  if (newElement instanceof Element) heldMorphs.set(element, newElement.cloneNode(true))
}

const releaseHeldMorphs = () => {
  heldMorphs.forEach((newElement, element) => {
    if (!element.isConnected) {
      heldMorphs.delete(element)
    } else if (!isOpenDialog(element) && !holdsOpenDialog(element)) {
      heldMorphs.delete(element)
      Turbo.morphElements(element, newElement)
    }
  })
}

document.addEventListener("turbo:before-morph-element", (event) => {
  const hostsOpenDialog = event.target instanceof Element && event.target.matches(OVERLAY_ROOT_SELECTOR) && holdsOpenDialog(event.target)
  if (isOpenDialog(event.target) || hostsOpenDialog) {
    event.preventDefault()
    holdMorph(event.target, event.detail?.newElement)
  }
})

document.addEventListener("close", (event) => {
  if (event.target instanceof HTMLDialogElement && heldMorphs.size > 0) queueMicrotask(releaseHeldMorphs)
}, true)

document.addEventListener("turbo:before-cache", () => heldMorphs.clear())

document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (isOpenDialog(event.target) || holdsOpenDialog(event.target)) event.preventDefault()
})
