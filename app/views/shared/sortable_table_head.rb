# frozen_string_literal: true

class Views::Shared::SortableTableHead < Views::Base
  LINK_CLASSES = [
    "group inline-flex items-center gap-1 rounded-sm transition-colors",
    "hover:text-foreground",
    "focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring"
  ].freeze

  def initialize(label:, column:, sort:, href:, **attrs)
    @label  = label
    @column = column.to_s
    @sort   = sort
    @href   = href
    @attrs  = attrs
  end

  def view_template
    TableHead(aria: { sort: aria_sort }, **@attrs) do
      a(href: @href, class: LINK_CLASSES, data: { turbo_prefetch: "false" }) do
        plain @label
        span(class: indicator_classes) { arrow_icon }
        span(class: "sr-only") { sort_announcement }
      end
    end
  end

  private

  def active? = @sort.active?(@column)

  def aria_sort
    return "none" unless active?

    @sort.ascending? ? "ascending" : "descending"
  end

  def indicator_classes
    return "opacity-100" if active?

    "opacity-0 transition-opacity group-hover:opacity-60 group-focus-visible:opacity-60"
  end

  def arrow_icon
    name = active? && !@sort.ascending? ? "arrow-long-down" : "arrow-long-up"

    heroicon name, variant: :outline, options: { class: "size-3.5" }
  end

  def sort_announcement
    return "sort ascending" unless active?

    @sort.ascending? ? "sorted ascending" : "sorted descending"
  end
end
