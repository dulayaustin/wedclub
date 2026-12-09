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
const HELD_REMOVAL = Symbol("held removal")
const ARIA_WIRED_CONTROLLERS = ["ruby-ui--sheet", "ruby-ui--dialog", "ruby-ui--alert-dialog"]
const ARIA_WIRED_SELECTOR = ARIA_WIRED_CONTROLLERS.map((identifier) => `[data-controller~='${identifier}']`).join(", ")

const pruneDisconnectedHolds = () => {
  heldMorphs.forEach((_newElement, element) => {
    if (!element.isConnected) heldMorphs.delete(element)
  })
}

const holdMorph = (element, newElement) => {
  pruneDisconnectedHolds()
  heldMorphs.set(element, newElement instanceof Element ? newElement.cloneNode(true) : HELD_REMOVAL)
}

const rewireAria = (controllerElement) => {
  ARIA_WIRED_CONTROLLERS.forEach((identifier) => {
    if (!controllerElement.isConnected || !controllerElement.matches(`[data-controller~='${identifier}']`)) return
    const controller = window.Stimulus?.getControllerForElementAndIdentifier(controllerElement, identifier)
    if (typeof controller?.wireAria === "function") {
      controller.wireAria()
    } else if (typeof controller?.wireTrigger === "function") {
      controller.triggerTargets.forEach((trigger) => controller.wireTrigger(trigger))
    }
  })
}

const morphedAriaRoots = new Set()

const rewireMorphedAriaRoots = () => {
  morphedAriaRoots.forEach(rewireAria)
  morphedAriaRoots.clear()
}

const releaseHeldMorphs = () => {
  pruneDisconnectedHolds()
  heldMorphs.forEach((newElement, element) => {
    if (isOpenDialog(element) || holdsOpenDialog(element)) return

    heldMorphs.delete(element)
    if (newElement === HELD_REMOVAL) {
      element.remove()
    } else {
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

document.addEventListener("turbo:morph-element", (event) => {
  const ariaRoot = event.target instanceof Element ? event.target.closest(ARIA_WIRED_SELECTOR) : null
  if (!ariaRoot) return
  if (morphedAriaRoots.size === 0) queueMicrotask(rewireMorphedAriaRoots)
  morphedAriaRoots.add(ariaRoot)
})

document.addEventListener("close", (event) => {
  if (event.target instanceof HTMLDialogElement && heldMorphs.size > 0) queueMicrotask(releaseHeldMorphs)
}, true)

document.addEventListener("turbo:before-cache", () => {
  if (heldMorphs.size > 0) queueMicrotask(releaseHeldMorphs)
})

document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (isOpenDialog(event.target) || holdsOpenDialog(event.target)) event.preventDefault()
})
