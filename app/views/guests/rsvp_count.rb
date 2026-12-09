# frozen_string_literal: true

# The exponent-style count riding on the top right of an RSVP filter link. Each one
# carries its own id so a reply can refresh the counts without disturbing the
# active filter.
class Views::Guests::RsvpCount < Views::Base
  # Theme tokens rather than raw palette colors, so the counts follow light/dark mode.
  COLORS = {
    "attending" => "text-success",
    "declined" => "text-destructive",
    "no_reply" => "text-warning"
  }.freeze

  MUTED = "text-muted-foreground"

  def self.dom_id(filter) = "guest-count-#{filter}"

  def initialize(filter:, count:, plus_one_count: 0)
    @filter = filter
    @count = count
    @plus_one_count = plus_one_count
  end

  def view_template
    sup(
      id: self.class.dom_id(@filter),
      title: (plus_one_title if @plus_one_count.positive?),
      class: [ "self-start ml-0.5 text-[0.625rem] font-semibold leading-none tabular-nums", color_class ]
    ) do
      plain @count.to_s
      plain "+#{@plus_one_count}" if @plus_one_count.positive?
    end
  end

  private

  def plus_one_title
    "#{@count} #{"guest".pluralize(@count)} + #{@plus_one_count} #{"plus one".pluralize(@plus_one_count)}"
  end

  def color_class = COLORS.fetch(@filter, MUTED)
end
