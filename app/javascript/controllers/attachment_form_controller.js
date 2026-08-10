import { Controller } from "@hotwired/stimulus"

// Submits an attachment upload form via XHR so we can show a real upload progress
// bar (Turbo's fetch submission doesn't expose upload progress). The turbo_stream
// response is handed back to Turbo, which updates the page and fires the toast.
export default class extends Controller {
  static targets = ["submit", "progress", "bar", "percent"]

  connect() {
    if (this.hasSubmitTarget) this.submitLabel = this.submitTarget.textContent
  }

  submit(event) {
    event.preventDefault()
    event.stopPropagation() // keep Turbo from also handling this submission

    const form = this.element
    const xhr = new XMLHttpRequest()
    xhr.open("POST", form.action)
    xhr.setRequestHeader("Accept", "text/vnd.turbo-stream.html")

    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = true
      this.submitTarget.classList.add("cursor-progress")
      this.submitTarget.textContent = "Saving..."
    }

    if (this.#hasFile()) {
      this.#setProgress(0)
      this.#toggleProgress(true)
      xhr.upload.addEventListener("progress", (e) => {
        if (e.lengthComputable) this.#setProgress((e.loaded / e.total) * 100)
      })
    }

    xhr.addEventListener("load", () => this.#onComplete(xhr))
    xhr.addEventListener("error", () => this.#reset())
    xhr.addEventListener("abort", () => this.#reset())
    xhr.send(new FormData(form))
  }

  #onComplete(xhr) {
    const success = xhr.status >= 200 && xhr.status < 300
    // Success streams update the row/content/attachment region (form stays);
    // a 422 response replaces the form with validation errors.
    if (xhr.responseText) window.Turbo.renderStreamMessage(xhr.responseText)
    this.#reset()
    if (!success) return

    this.#resetFileInput()
    // XHR bypasses Turbo, so turbo:submit-end never fires. Hosts that need to
    // react to a successful save (closing a dialog) listen for this instead.
    this.dispatch("success", { detail: { success: true } })
  }

  #reset() {
    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = false
      this.submitTarget.classList.remove("cursor-progress")
      this.submitTarget.textContent = this.submitLabel
    }
    this.#toggleProgress(false)
  }

  #toggleProgress(show) {
    if (this.hasProgressTarget) this.progressTarget.classList.toggle("hidden", !show)
  }

  #setProgress(value) {
    const pct = Math.round(value)
    if (this.hasBarTarget) {
      const indicator = this.barTarget.firstElementChild
      if (indicator) indicator.style.transform = `translateX(-${100 - pct}%)`
      this.barTarget.setAttribute("aria-valuenow", pct)
    }
    if (this.hasPercentTarget) this.percentTarget.textContent = `${pct}%`
  }

  #hasFile() {
    const input = this.#fileInput()
    return Boolean(input && input.files && input.files.length > 0)
  }

  #resetFileInput() {
    const input = this.#fileInput()
    if (input) input.value = "" // clear selection so the input reflects the saved state
  }

  #fileInput() {
    return this.element.querySelector("input[type=file]")
  }
}
