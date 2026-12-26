module GuestGroupRsvpSummaries
  extend ActiveSupport::Concern

  private

  def rsvp_tallies
    @rsvp_tallies ||= Guests::GroupRsvpTallies.new(guests: current_event.invited_guests).call
  end

  def rsvp_summary_streams(guest_group_ids)
    current_event.guest_groups.where(id: guest_group_ids.compact).map do |guest_group|
      replace_view(
        Views::GuestGroups::RsvpSummary.dom_id(guest_group),
        Views::GuestGroups::RsvpSummary.new(guest_group: guest_group, tally: rsvp_tallies[guest_group.id])
      )
    end
  end
end
