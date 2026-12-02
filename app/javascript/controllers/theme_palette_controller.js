import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["selected", "chip", "chipTemplate", "empty", "preset", "picker", "customName", "addButton", "summary", "hex"]
  static values = { maximum: Number, presets: Array }

  connect() {
    this.nameEdited = false
    this.#refresh()
  }

  togglePreset(event) {
    const { name, hex } = event.params
    const existing = this.#chipFor(hex)
    if (existing) {
      existing.remove()
      this.#refresh()
    } else {
      this.#add(name, hex)
    }
  }

  addCustom(event) {
    event.preventDefault()
    const hex = this.pickerTarget.value.toUpperCase()
    const name = this.customNameTarget.value.trim() || this.#closestPresetName(hex)
    const existing = this.#chipFor(hex)
    if (!existing && this.#full) return

    existing?.remove()
    this.#add(name, hex)

    this.customNameTarget.value = ""
    this.nameEdited = false
  }

  remove(event) {
    event.preventDefault()
    event.target.closest("[data-theme-palette-target='chip']")?.remove()
    this.#refresh()
  }

  pickColor() {
    this.hexTarget.value = this.pickerTarget.value.toUpperCase()
    this.hexTarget.removeAttribute("aria-invalid")
    this.#suggestName()
  }

  typeHex() {
    const typed = this.hexTarget.value.trim()
    const hex = (typed.startsWith("#") ? typed : `#${typed}`).toUpperCase()
    const valid = /^#[0-9A-F]{6}$/.test(hex)

    this.hexTarget.toggleAttribute("aria-invalid", !valid && typed.length > 0)
    if (!valid) return

    this.pickerTarget.value = hex.toLowerCase()
    this.#suggestName()
  }

  resetHex() {
    this.hexTarget.value = this.pickerTarget.value.toUpperCase()
    this.hexTarget.removeAttribute("aria-invalid")
  }

  #suggestName() {
    if (this.nameEdited) return
    this.customNameTarget.value = this.#closestPresetName(this.pickerTarget.value)
  }

  markNameEdited() {
    this.nameEdited = this.customNameTarget.value.trim() !== ""
  }

  get #full() {
    return this.chipTargets.length >= this.maximumValue
  }

  #add(name, hex) {
    if (this.#full) return

    const chip = this.chipTemplateTarget.content.firstElementChild.cloneNode(true)
    chip.dataset.hex = hex
    chip.title = hex
    chip.querySelector("[data-role='swatch']").style.backgroundColor = hex
    chip.querySelector("[data-role='name']").textContent = name
    chip.querySelector("[data-role='name-input']").value = name
    chip.querySelector("[data-role='hex-input']").value = hex
    chip.querySelector("[data-role='remove']").setAttribute("aria-label", `Remove ${name}`)
    this.selectedTarget.appendChild(chip)
    this.#refresh()
  }

  #chipFor(hex) {
    return this.chipTargets.find((chip) => chip.dataset.hex.toUpperCase() === hex.toUpperCase())
  }

  #refresh() {
    const selectedHexes = new Set(this.chipTargets.map((chip) => chip.dataset.hex.toUpperCase()))
    const full = this.#full

    this.emptyTarget.classList.toggle("hidden", selectedHexes.size > 0)
    this.presetTargets.forEach((preset) => {
      const pressed = selectedHexes.has(preset.dataset.themePaletteHexParam.toUpperCase())
      preset.setAttribute("aria-pressed", pressed)
      preset.disabled = full && !pressed
    })
    this.addButtonTarget.disabled = full
    this.#renderSummary()
  }

  #renderSummary() {
    if (!this.hasSummaryTarget) return

    const swatches = this.chipTargets.map((chip) => {
      const swatch = document.createElement("span")
      swatch.className = "size-4 rounded-full ring-1 ring-border"
      swatch.style.backgroundColor = chip.querySelector("[data-role='swatch']").style.backgroundColor
      swatch.title = `${chip.querySelector("[data-role='name']").textContent} (${chip.dataset.hex})`
      return swatch
    })
    this.summaryTarget.replaceChildren(...swatches)
  }

  #closestPresetName(hex) {
    const target = this.#rgb(hex)
    let closest = this.presetsValue[0]
    let closestDistance = Infinity
    this.presetsValue.forEach((preset) => {
      const distance = this.#rgb(preset.hex).reduce((sum, channel, index) => sum + (channel - target[index]) ** 2, 0)
      if (distance < closestDistance) {
        closest = preset
        closestDistance = distance
      }
    })
    return closest?.name ?? hex
  }

  #rgb(hex) {
    return hex.replace("#", "").match(/../g).map((pair) => parseInt(pair, 16))
  }
}
