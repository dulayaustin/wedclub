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

  def initialize(filter:, count:)
    @filter = filter
    @count = count
  end

  def view_template
    sup(
      id: self.class.dom_id(@filter),
      class: [ "self-start ml-0.5 text-[0.625rem] font-semibold leading-none tabular-nums", color_class ]
    ) { @count.to_s }
  end

  private

  # A zero count is not worth coloring — nothing is outstanding, so it stays quiet.
  def color_class = @count.zero? ? MUTED : COLORS.fetch(@filter, MUTED)
end
