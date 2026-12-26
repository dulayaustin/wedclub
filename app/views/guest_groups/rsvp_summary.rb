# frozen_string_literal: true

class Views::GuestGroups::RsvpSummary < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-rsvp-summary"

  def initialize(guest_group:, tally:)
    @guest_group = guest_group
    @tally = tally
  end

  def view_template
    span(id: self.class.dom_id(@guest_group), title: breakdown, class: "shrink-0 text-xs tabular-nums text-muted-foreground") do
      span(class: ("font-medium text-success" if @tally.attending.positive?)) { @tally.attending.to_s }
      plain " of #{@tally.seats} attending"
    end
  end

  private

  def breakdown
    "#{@tally.seats} #{"seat".pluralize(@tally.seats)}: " \
      "#{@tally.attending} attending, #{@tally.declined} declined, #{@tally.no_reply} no reply"
  end
end
