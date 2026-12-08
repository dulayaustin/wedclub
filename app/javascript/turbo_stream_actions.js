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

document.addEventListener("turbo:before-morph-element", (event) => {
  const hostsOpenDialog = event.target instanceof Element && event.target.matches(OVERLAY_ROOT_SELECTOR) && holdsOpenDialog(event.target)
  if (isOpenDialog(event.target) || hostsOpenDialog) event.preventDefault()
})

document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (isOpenDialog(event.target) || holdsOpenDialog(event.target)) event.preventDefault()
})
