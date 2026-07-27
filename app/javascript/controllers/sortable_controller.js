import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import Sortable from "sortablejs"

// Mounted on every checklist item list — one per group plus the ungrouped
// "Other" list. All lists of one checklist share the same `group` value, which
// is what lets an item be dragged between them.
export default class extends Controller {
  static values = { url: String, group: String, groupId: String }

  connect() {
    this.sortable = Sortable.create(this.element, {
      group: this.groupValue,
      handle: "[data-sortable-handle]",
      filter: "[data-sortable-placeholder]",
      animation: 150,
      // Mouse events rather than native HTML5 drag-and-drop: better on touch,
      // and drivable from a system spec.
      forceFallback: true,
      onEnd: (event) => this.persist(event)
    })
  }

  disconnect() {
    this.sortable?.destroy()
    this.sortable = null
  }

  // `onEnd` fires on the source list's instance, so read the destination list off
  // the event rather than using this.element.
  async persist(event) {
    const list = event.to
    const url = list.dataset.sortableUrlValue
    const groupId = list.dataset.sortableGroupIdValue ?? ""
    const itemIds = Array.from(list.querySelectorAll("[data-id]"), (row) => row.dataset.id)

    const body = new URLSearchParams()
    body.append("checklist_group_id", groupId)
    itemIds.forEach((id) => body.append("checklist_item_ids[]", id))

    const response = await fetch(url, {
      method: "PATCH",
      headers: {
        "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content,
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "text/vnd.turbo-stream.html"
      },
      body
    })

    // 422 also carries a body render, which reverts the optimistic drag.
    if (response.ok || response.status === 422) {
      Turbo.renderStreamMessage(await response.text())
    }
  }
}
