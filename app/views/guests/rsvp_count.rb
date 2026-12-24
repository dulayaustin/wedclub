# frozen_string_literal: true

class Views::Guests::RsvpCount < Views::Base
  # Theme tokens rather than raw palette colors, so the counts follow light/dark mode.
  COLORS = {
    "attending" => "text-success",
    "declined" => "text-destructive",
    "no_reply" => "text-warning"
  }.freeze

  MUTED = "text-muted-foreground"

  PLACEMENTS = %w[menu trigger].freeze

  def self.dom_id(filter, placement = "menu")
    placement == "trigger" ? "guest-active-count-#{filter}" : "guest-count-#{filter}"
  end

  def initialize(filter:, count:, plus_one_count: 0, placement: "menu")
    @filter = filter
    @count = count
    @plus_one_count = plus_one_count
    @placement = placement
  end

  def view_template
    span(
      id: self.class.dom_id(@filter, @placement),
      title: (plus_one_title if @plus_one_count.positive?),
      class: placement_class
    ) do
      plain @count.to_s
      plain "+#{@plus_one_count}" if @plus_one_count.positive?
    end
  end

  private

  def plus_one_title
    "#{@count} #{"guest".pluralize(@count)} + #{@plus_one_count} #{"plus one".pluralize(@plus_one_count)}"
  end

  def placement_class
    return "tabular-nums" if @placement == "trigger"

    [ "ml-auto text-xs tabular-nums", color_class ]
  end

  def color_class = COLORS.fetch(@filter, MUTED)
end
