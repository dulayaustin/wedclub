# frozen_string_literal: true

class Views::EntourageTags::ColorForm < Views::Base
  OPTION_CLASS = "inline-flex cursor-pointer items-center gap-2 rounded-full border border-border bg-background " \
                 "py-1 pl-1 pr-3 text-sm has-[:checked]:border-primary has-[:checked]:ring-2 has-[:checked]:ring-primary/30 " \
                 "has-[:focus-visible]:ring-2 has-[:focus-visible]:ring-ring"

  def self.dom_id(entourage_tag) = "entourage-tag-color-form-#{entourage_tag.id}"

  def self.frame_id(entourage_tag) = "#{dom_id(entourage_tag)}-frame"

  def initialize(entourage_tag:, palette:)
    @entourage_tag = entourage_tag
    @palette = palette
    @saved_color = entourage_tag.color_in_database
  end

  def view_template
    div(id: self.class.dom_id(@entourage_tag), class: "space-y-4") do
      render Views::EntourageTags::ColorPreview.new(entourage_tag: @entourage_tag)

      Form(action: entourage_tag_color_path(@entourage_tag), method: :post, data: { controller: "auto-submit" }) do
        input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
        input(type: :hidden, name: "_method", value: "patch")

        FormField do
          div(class: "flex flex-wrap gap-2", role: "radiogroup", aria: { label: "Color" }) do
            default_option
            color_options.each { |theme_color| color_option(theme_color) }
          end
          if @palette.size <= EntourageTag::STANDARD_COLORS.size
            Text(size: "2", weight: "muted") { "Add colors to the event's theme palette for more options." }
          end
          FormFieldError { @entourage_tag.errors[:color].first }
        end
      end
    end
  end

  private

  def default_option
    label(class: OPTION_CLASS) do
      color_radio(value: "", checked: @saved_color.blank?)
      span(class: "size-5 rounded-full ring-1 ring-border bg-sky-500")
      span { "Default" }
    end
  end

  def color_option(theme_color)
    label(class: OPTION_CLASS, title: theme_color.hex) do
      color_radio(value: theme_color.hex, checked: @saved_color == theme_color.hex)
      span(class: "size-5 rounded-full ring-1 ring-border", style: "background-color: #{theme_color.swatch_hex}")
      span { theme_color.name }
    end
  end

  def color_radio(value:, checked:)
    input(
      type:    :radio,
      name:    "entourage_tag[color]",
      value:   value,
      checked: checked,
      class:   "sr-only",
      data:    { action: "change->auto-submit#submit" }
    )
  end

  def color_options
    return @palette if @saved_color.blank? || @palette.any? { |palette_color| palette_color.hex == @saved_color }

    @palette + [ ThemeColor.new(name: @saved_color, hex: @saved_color) ]
  end
end
