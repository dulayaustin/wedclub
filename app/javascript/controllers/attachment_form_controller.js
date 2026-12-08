import { Controller } from "@hotwired/stimulus"

// Submits an attachment upload form via XHR so we can show a real upload progress
// bar (Turbo's fetch submission doesn't expose upload progress). The turbo_stream
// response is handed back to Turbo, which updates the page and fires the toast.
export default class extends Controller {
  static targets = ["submit", "fileInput", "progress", "bar", "percent"]

  connect() {
    if (this.hasSubmitTarget) this.submitLabel = this.submitTarget.textContent
  }

  upload() {
    if (this.uploading || !this.#hasFile()) return
    this.element.requestSubmit()
  }

  submit(event) {
    if (event.target !== this.element) return

    event.preventDefault()
    event.stopPropagation() // keep Turbo from also handling this submission

    if (this.uploading) return
    this.uploading = true

    const form = this.element
    const formData = new FormData(form)
    const xhr = new XMLHttpRequest()
    xhr.open("POST", form.action)
    xhr.setRequestHeader("Accept", "text/vnd.turbo-stream.html")

    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = true
      this.submitTarget.classList.add("cursor-progress")
      this.submitTarget.textContent = "Saving..."
    }
    this.lockedFileInput = this.hasFileInputTarget ? this.fileInputTarget : null
    if (this.lockedFileInput) this.lockedFileInput.disabled = true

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
    xhr.send(formData)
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
    this.uploading = false
    if (this.lockedFileInput?.isConnected) this.lockedFileInput.disabled = false
    this.lockedFileInput = null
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
      const indicator = this.barTarget.querySelector("[data-slot='progress-indicator']")
      if (indicator) indicator.style.width = `${pct}%`
      this.barTarget.setAttribute("aria-valuenow", pct)
      this.barTarget.setAttribute("aria-valuetext", `${pct}%`)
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
