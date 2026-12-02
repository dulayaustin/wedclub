# frozen_string_literal: true

class Views::Events::ThemeSection < Views::Base
  CUSTOM_COLOR_DEFAULT = "#C9A9A6"

  def initialize(event:)
    @event = event
    @theme_colors = event.theme_color_list
    @selected_hexes = @theme_colors.map(&:hex)
  end

  def view_template
    Accordion(
      data: {
        controller:                  "theme-palette",
        theme_palette_maximum_value: ThemeColor::MAXIMUM_PER_EVENT,
        theme_palette_presets_value: ThemeColor::PRESETS.map(&:to_h).to_json
      }
    ) do
      AccordionItem(open: expanded?, class: "border rounded-lg") do
        AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
          div(class: "flex items-center gap-3") do
            span(class: "text-sm font-medium") { "Theme" }
            render_summary
          end
          AccordionIcon()
        end

        AccordionContent do
          div(class: "space-y-4 px-4 pb-4") do
            render_description_field
            render_palette_field
            render_custom_color_field
          end
        end
      end
    end
  end

  private

  def expanded?
    @event.theme_description.present? || @theme_colors.any? ||
      @event.errors.include?(:theme_description) || @event.errors.include?(:theme_colors)
  end

  def render_summary
    span(class: "flex gap-1", data: { theme_palette_target: "summary" }) do
      @theme_colors.each { |theme_color| summary_swatch(theme_color) }
    end
  end

  def summary_swatch(theme_color)
    span(
      class: "size-4 rounded-full ring-1 ring-border",
      style: "background-color: #{theme_color.swatch_hex}",
      title: "#{theme_color.name} (#{theme_color.hex})"
    )
  end

  def render_description_field
    FormField do
      FormFieldLabel(for: "event_theme_description") { "Description" }
      Textarea(
        id:          "event_theme_description",
        name:        "event[theme_description]",
        rows:        3,
        placeholder: "Barong & Filipiniana attire"
      ) { @event.theme_description.to_s }
      FormFieldError { @event.errors[:theme_description].first }
    end
  end

  def render_palette_field
    FormField do
      p(id: "event_theme_colors_label", class: "text-sm font-medium leading-none") { "Color Palette" }
      input(
        type:         :hidden,
        name:         "event[theme_colors][]",
        value:        "",
        autocomplete: "off",
        data:         { ruby_ui__form_field_target: "input" }
      )

      render_selected_colors
      render_presets

      FormFieldError { @event.errors[:theme_colors].first }
    end
  end

  def render_selected_colors
    div(
      class: "flex flex-wrap gap-2 min-h-8",
      role:  "group",
      aria:  { labelledby: "event_theme_colors_label" },
      data:  { theme_palette_target: "selected" }
    ) do
      @theme_colors.each { |theme_color| selected_chip(theme_color) }
    end
    p(class: "text-sm text-muted-foreground #{'hidden' if @selected_hexes.any?}", data: { theme_palette_target: "empty" }) do
      "No colors picked yet. Choose from the presets or add your own."
    end
    template(data: { theme_palette_target: "chipTemplate" }) do
      selected_chip(ThemeColor.new(name: "", hex: "#000000"))
    end
  end

  def selected_chip(theme_color)
    span(
      class: "inline-flex items-center gap-2 rounded-full border border-border bg-background py-1 pl-1 pr-2 text-sm",
      title: theme_color.hex,
      data:  { theme_palette_target: "chip", hex: theme_color.hex }
    ) do
      span(
        class: "size-5 rounded-full ring-1 ring-border",
        style: "background-color: #{theme_color.swatch_hex}",
        data:  { role: "swatch" }
      )
      span(data: { role: "name" }) { theme_color.name }
      input(type: :hidden, name: "event[theme_colors][][name]", value: theme_color.name, data: { role: "name-input" })
      input(type: :hidden, name: "event[theme_colors][][hex]", value: theme_color.hex, data: { role: "hex-input" })
      button(
        type:  :button,
        class: "text-muted-foreground hover:text-foreground",
        aria:  { label: "Remove #{theme_color.name}" },
        data:  { action: "theme-palette#remove", role: "remove" }
      ) { heroicon "x-mark", variant: :outline, options: { class: "size-4" } }
    end
  end

  def render_presets
    p(class: "text-sm font-medium text-muted-foreground pt-1") { "Presets" }
    div(class: "grid grid-cols-4 sm:grid-cols-6 gap-2") do
      ThemeColor::PRESETS.each { |preset| preset_button(preset) }
    end
  end

  def preset_button(preset)
    button(
      type:  :button,
      title: "#{preset.name} (#{preset.hex})",
      class: "group flex flex-col items-center gap-1 rounded-md p-1 text-center text-xs hover:bg-muted " \
             "aria-pressed:bg-muted aria-pressed:font-medium disabled:cursor-not-allowed disabled:opacity-40",
      aria:  { pressed: @selected_hexes.include?(preset.hex).to_s },
      data:  {
        action:                   "theme-palette#togglePreset",
        theme_palette_target:     "preset",
        theme_palette_name_param: preset.name,
        theme_palette_hex_param:  preset.hex
      }
    ) do
      span(
        class: "size-8 rounded-full ring-1 ring-border group-aria-pressed:ring-2 group-aria-pressed:ring-primary " \
               "group-aria-pressed:ring-offset-2 group-aria-pressed:ring-offset-background",
        style: "background-color: #{preset.hex}"
      )
      span(class: "leading-tight") { preset.name }
    end
  end

  def render_custom_color_field
    FormField do
      FormFieldLabel(for: "event_theme_color_picker") { "Custom color" }
      div(class: "flex items-center gap-2") do
        input(
          id:    "event_theme_color_picker",
          type:  :color,
          value: CUSTOM_COLOR_DEFAULT,
          class: "h-9 w-12 shrink-0 cursor-pointer rounded-md border border-border bg-background p-1",
          data:  { theme_palette_target: "picker", action: "input->theme-palette#pickColor" }
        )
        input(
          id:             "event_theme_color_hex",
          type:           :text,
          value:          CUSTOM_COLOR_DEFAULT,
          maxlength:      7,
          spellcheck:     "false",
          autocomplete:   "off",
          class:          "h-9 w-24 shrink-0 rounded-md border border-border bg-background px-2 font-mono text-sm uppercase " \
                          "focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring " \
                          "aria-invalid:border-destructive aria-invalid:focus-visible:ring-destructive",
          aria:           { label: "Custom color hex code" },
          data:           {
            theme_palette_target: "hex",
            action:               "input->theme-palette#typeHex blur->theme-palette#resetHex keydown.enter->theme-palette#addCustom"
          }
        )
        Input(
          id:          "event_theme_color_name",
          type:        :text,
          placeholder: "Color name, e.g. Dusty Rose",
          maxlength:   ThemeColor::NAME_MAXIMUM_LENGTH,
          aria:        { label: "Custom color name" },
          data:        {
            theme_palette_target: "customName",
            action:               "input->theme-palette#markNameEdited keydown.enter->theme-palette#addCustom"
          }
        )
        Button(
          type:    :button,
          variant: :outline,
          class:   "shrink-0",
          data:    { theme_palette_target: "addButton", action: "theme-palette#addCustom" }
        ) { "Add" }
      end
      FormFieldError()
    end
  end
end
