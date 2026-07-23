import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="address-cascade"
const OTHER = "__other__"

export default class extends Controller {
  static targets = [
    "countrySelect", "countryValue", "countryText",
    "stateSelect", "stateValue", "stateText",
    "citySelect", "cityValue", "cityText"
  ]

  static values = { url: String }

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

  countryTyped() { this.countryValueTarget.value = this.countryTextTarget.value }
  stateTyped() { this.stateValueTarget.value = this.stateTextTarget.value }
  cityTyped() { this.cityValueTarget.value = this.cityTextTarget.value }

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
