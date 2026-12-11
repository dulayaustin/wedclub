# frozen_string_literal: true

class Views::Guests::Priority < Views::Base
  PLACEMENTS = %w[desktop mobile].freeze

  LEVEL_FILL_CLASSES = { 1 => "bg-primary/40", 2 => "bg-primary/70", 3 => "bg-primary" }.freeze
  BAR_HEIGHT_CLASSES = { 1 => "h-2", 2 => "h-3", 3 => "h-4" }.freeze
  EMPTY_BAR_CLASS = "bg-muted-foreground/20"

  def self.dom_id(guest, placement) = "guest-priority-#{placement}-#{guest.id}"

  def initialize(guest:, placement:)
    @guest = guest
    @placement = placement
  end

  def view_template
    div(id: self.class.dom_id(@guest, @placement), class: "inline-flex items-center gap-2") do
      limited_access? ? render_meter : render_picker
      span(class: [ "text-xs whitespace-nowrap", @guest.priority_level ? "font-medium" : "text-muted-foreground" ]) do
        @guest.priority_level_label
      end
    end
  end

  private

  def render_picker
    Form(
      action: guest_path(@guest),
      method: :post,
      role: "group",
      aria: { label: "Priority level" },
      class: "inline-flex items-end"
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      levels.each { |level| render_level_button(level) }
    end
  end

  def render_level_button(level)
    current = @guest.priority_level == level

    Tooltip do
      TooltipTrigger do
        button(
          type: :submit,
          name: "guest[priority_level]",
          value: current ? "" : level,
          aria: { label: Guest::PRIORITY_LEVEL_LABELS.fetch(level), pressed: current.to_s },
          class: "group flex h-6 w-2.5 cursor-pointer items-end justify-center rounded-sm " \
                 "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
        ) { render_bar(level, hover: true) }
      end
      TooltipContent(class: "px-2.5 py-1.5 text-xs") do
        current ? "Clear priority" : "Set to #{Guest::PRIORITY_LEVEL_LABELS.fetch(level)}"
      end
    end
  end

  def render_meter
    span(
      role: "img",
      aria: { label: "Priority: #{@guest.priority_level_label}" },
      class: "inline-flex h-6 items-end"
    ) do
      levels.each { |level| span(class: "flex w-2.5 justify-center") { render_bar(level) } }
    end
  end

  def render_bar(level, hover: false)
    span(
      aria: { hidden: "true" },
      class: [
        "w-1.5 rounded-sm transition-colors",
        BAR_HEIGHT_CLASSES.fetch(level),
        filled?(level) ? LEVEL_FILL_CLASSES.fetch(@guest.priority_level) : EMPTY_BAR_CLASS,
        ("group-hover:bg-primary/60" if hover && !filled?(level))
      ]
    )
  end

  def filled?(level) = @guest.priority_level.present? && level <= @guest.priority_level

  def levels = Guest::PRIORITY_LEVEL_LABELS.keys
end
