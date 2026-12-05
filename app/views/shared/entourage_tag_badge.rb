# frozen_string_literal: true

class Views::Shared::EntourageTagBadge < Views::Base
  DEFAULT_VARIANT = :sky

  def initialize(entourage_tag:)
    @entourage_tag = entourage_tag
  end

  def view_template
    theme_color = @entourage_tag.theme_color
    return Badge(variant: DEFAULT_VARIANT) { @entourage_tag.name } unless theme_color

    Badge(
      variant: :outline,
      style: "background-color: #{theme_color.swatch_hex}; color: #{theme_color.text_hex}",
      data: { theme_color: theme_color.hex }
    ) { @entourage_tag.name }
  end
end
