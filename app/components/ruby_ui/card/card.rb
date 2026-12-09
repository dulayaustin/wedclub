# frozen_string_literal: true

module RubyUI
  # A container for a header, content and footer, like shadcn's Card. The card
  # owns the spacing: it stacks its parts with --card-spacing as gap and
  # vertical padding, and each part pads only its sides. size: :sm tightens
  # the spacing and the title; it is exposed as data-size for the parts.
  class Card < Base
    SIZES = %i[default sm].freeze

    def initialize(size: :default, **attrs)
      @size = size.to_s.to_sym
      @size = :default unless SIZES.include?(@size) # nil or unknown: default size
      super(**attrs)
    end

    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        data: { slot: "card", size: @size },
        class: [
          "group/card rounded-xl border bg-card text-card-foreground shadow-xs",
          "[--card-spacing:--spacing(4)] data-[size=sm]:[--card-spacing:--spacing(3)]",
          "has-[>img:first-child]:pt-0 *:[img:first-child]:rounded-t-xl *:[img:last-child]:rounded-b-xl"
        ]
      }
    end
  end
end
