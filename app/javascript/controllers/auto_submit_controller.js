import { Controller } from "@hotwired/stimulus"

// Submits the controller's form as soon as an input fires the wired action.
// Used by checklist item rows to persist the done-toggle on checkbox change.
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
