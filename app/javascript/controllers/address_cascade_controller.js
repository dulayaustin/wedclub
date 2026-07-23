import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="address-cascade"
//
// Drives the Country -> Province -> City address cascade. The Philippines is the
// only structured country (its Province/City come from PSGC dropdowns); every
// other country falls back to free-text Province/City entry.
//
// Each field has three elements:
//   - a hidden "value" input (name=...[country]) — the single source of truth
//     that actually submits;
//   - a decorative <select> (no name) that drives the cascade;
//   - a "text" input for manual/free-text entry.
//
// A dependent field is shown in one of three modes:
//   - dropdown: <select> visible + enabled (PH, with its parent chosen). Picking
//     "Other (not listed)" (OTHER) additionally reveals the text input.
//   - text: <select> hidden, text input visible (non-PH country, or a manually
//     entered parent).
//   - disabled: <select> visible but disabled, no text (parent not yet chosen).
//
// The server renders the correct initial mode, so connect() has nothing to do.
const OTHER = "__other__"

export default class extends Controller {
  static targets = [
    "countrySelect", "countryValue", "countryText",
    "stateSelect", "stateValue", "stateText",
    "citySelect", "cityValue", "cityText"
  ]

  static values = { url: String }

  // --- Select change handlers ---

  async countryChanged() {
    this.applyOther("country")
    this.syncValue("country")
    await this.refreshState()
  }

  async stateChanged() {
    this.applyOther("state")
    this.syncValue("state")
    await this.refreshCity()
  }

  cityChanged() {
    this.applyOther("city")
    this.syncValue("city")
  }

  // --- Manual text input handlers ---

  countryTyped() { this.countryValueTarget.value = this.countryTextTarget.value }
  stateTyped() { this.stateValueTarget.value = this.stateTextTarget.value }
  cityTyped() { this.cityValueTarget.value = this.cityTextTarget.value }

  // --- Cascade refresh ---

  async refreshState() {
    const countryVal = this.countrySelectTarget.value
    const code = this.selectedCode(this.countrySelectTarget)

    this.stateTextTarget.value = ""
    if (code) {
      const options = await this.fetchOptions({ country: code })
      this.fillSelect(this.stateSelectTarget, options, "Select province")
      this.setMode("state", "dropdown")
    } else if (countryVal === "") {
      this.fillSelect(this.stateSelectTarget, [], "Select province")
      this.setMode("state", "disabled")
    } else {
      this.setMode("state", "text")
    }

    this.syncValue("state")
    await this.refreshCity()
  }

  async refreshCity() {
    const countryVal = this.countrySelectTarget.value
    const countryCode = this.selectedCode(this.countrySelectTarget)
    const stateVal = this.stateSelectTarget.value
    const stateCode = this.selectedCode(this.stateSelectTarget)

    this.cityTextTarget.value = ""
    if (countryVal === "") {
      this.fillSelect(this.citySelectTarget, [], "Select city / municipality")
      this.setMode("city", "disabled")
    } else if (!countryCode) {
      this.setMode("city", "text")
    } else if (stateVal === "") {
      this.fillSelect(this.citySelectTarget, [], "Select city / municipality")
      this.setMode("city", "disabled")
    } else if (stateVal === OTHER || !stateCode) {
      this.setMode("city", "text")
    } else {
      const options = await this.fetchOptions({ country: countryCode, state: stateCode })
      this.fillSelect(this.citySelectTarget, options, "Select city / municipality")
      this.setMode("city", "dropdown")
    }

    this.syncValue("city")
  }

  // --- Mode + value helpers ---

  setMode(field, mode) {
    const select = this[`${field}SelectTarget`]
    const text = this[`${field}TextTarget`]

    if (mode === "text") {
      select.hidden = true
      text.hidden = false
    } else {
      select.hidden = false
      select.disabled = mode === "disabled"
      text.hidden = true
      text.value = ""
    }
  }

  // In dropdown mode, reveal/hide the text input when OTHER is (de)selected.
  applyOther(field) {
    const select = this[`${field}SelectTarget`]
    if (select.hidden) return

    const text = this[`${field}TextTarget`]
    const other = select.value === OTHER
    text.hidden = !other
    if (other) {
      text.focus()
    } else {
      text.value = ""
    }
  }

  // Mirror the active control (text or select) into the submitting input.
  syncValue(field) {
    const select = this[`${field}SelectTarget`]
    const textActive = select.hidden || select.value === OTHER
    this[`${field}ValueTarget`].value = textActive
      ? this[`${field}TextTarget`].value
      : (select.value === "" ? "" : select.value)
  }

  fillSelect(select, options, placeholder) {
    select.replaceChildren()
    select.appendChild(this.makeOption("", placeholder))
    for (const option of options) {
      const el = this.makeOption(option.value, option.value)
      if (option.code) el.dataset.code = option.code
      select.appendChild(el)
    }
    select.appendChild(this.makeOption(OTHER, "Other (not listed)"))
    select.value = ""
  }

  makeOption(value, label) {
    const option = document.createElement("option")
    option.value = value
    option.textContent = label
    return option
  }

  selectedCode(select) {
    const option = select.selectedOptions[0]
    return option ? (option.dataset.code || "") : ""
  }

  async fetchOptions(params) {
    const url = new URL(this.urlValue, window.location.origin)
    Object.entries(params).forEach(([key, value]) => url.searchParams.set(key, value))
    try {
      const response = await fetch(url, { headers: { Accept: "application/json" } })
      if (!response.ok) return []
      const data = await response.json()
      return data.options || []
    } catch {
      return []
    }
  }
}
