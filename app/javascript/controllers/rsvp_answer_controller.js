import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  change() {
    const answers = this.element.closest("form").querySelectorAll("input[name='rsvp_reply[rsvp_status]']")

    answers.forEach((answer) => { answer.checked = false })
    answers[0]?.focus()
  }
}
