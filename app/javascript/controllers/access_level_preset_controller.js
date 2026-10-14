import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["role", "accessSelect"]
  static values = { defaults: Object }

  applyRoleDefault() {
    const accessLevel = this.defaultsValue[this.roleTarget.value]
    if (!accessLevel) return

    const input = this.accessSelectTarget.querySelector('[data-ruby-ui--select-target="input"]')
    const label = this.accessSelectTarget.querySelector('[data-ruby-ui--select-target="value"]')
    const items = this.accessSelectTarget.querySelectorAll('[data-ruby-ui--select-target="item"]')

    input.value = accessLevel
    items.forEach((item) => {
      const selected = item.dataset.value === accessLevel
      item.setAttribute("aria-selected", selected)
      if (selected) label.innerText = item.innerText
    })
  }
}
