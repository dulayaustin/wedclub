import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import Sortable from "sortablejs"

export default class extends Controller {
  static values = { url: String, group: String, groupId: String, groupParam: String, movedParam: String, idsParam: String }

  connect() {
    this.sortable = Sortable.create(this.element, {
      group: this.groupValue || undefined,
      handle: "[data-sortable-handle]",
      filter: "[data-sortable-placeholder]",
      animation: 150,
      // Mouse events rather than native HTML5 drag-and-drop: better on touch,
      // and drivable from a system spec.
      forceFallback: true,
      onEnd: (event) => {
        this.reattachCompanions(event.from, event.to)
        this.persist(event)
      }
    })
  }

  disconnect() {
    this.sortable?.destroy()
    this.sortable = null
  }

  // `onEnd` fires on the source list's instance, so read the destination list off
  // the event rather than using this.element.
  async persist(event) {
    if (event.from === event.to && event.oldIndex === event.newIndex) return

    const list = event.to
    const {
      sortableUrlValue: url,
      sortableGroupParamValue: groupParam,
      sortableMovedParamValue: movedParam,
      sortableIdsParamValue: idsParam
    } = list.dataset
    const itemIds = Array.from(list.querySelectorAll("[data-id]"), (row) => row.dataset.id)

    const body = new URLSearchParams()
    if (groupParam) body.append(groupParam, list.dataset.sortableGroupIdValue ?? "")
    if (movedParam && event.from !== event.to) body.append(movedParam, event.item.dataset.id)
    itemIds.forEach((id) => body.append(idsParam, id))

    const response = await fetch(url, {
      method: "PATCH",
      headers: {
        "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content,
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "text/vnd.turbo-stream.html"
      },
      body
    }).catch(() => null)

    if (!response || response.redirected) return this.reload()

    if (response.headers.get("Content-Type")?.includes("turbo-stream")) {
      Turbo.renderStreamMessage(await response.text())
    } else if (!response.ok) {
      this.reload()
    }
  }

  reattachCompanions(...lists) {
    lists.forEach((list) => {
      list.querySelectorAll("[data-sortable-companion-of]").forEach((companion) => {
        const ownerSelector = `[data-id="${companion.dataset.sortableCompanionOf}"]`
        const owner = lists.map((candidate) => candidate.querySelector(ownerSelector)).find(Boolean)
        owner?.after(companion)
      })
    })
  }

  reload() {
    Turbo.visit(window.location.href, { action: "replace" })
  }
}
