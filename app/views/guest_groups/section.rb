# frozen_string_literal: true

class Views::GuestGroups::Section < Views::Base
  include Views::Guests::SortableList

  EMPTY_MESSAGE = "No guests in this group yet. Drag a guest here or pick this group when editing a guest."
  STATIC_EMPTY_MESSAGE = "No guests in this group yet."

  def self.body_dom_id(guest_group) = "guest-group-#{guest_group.id}"

  def initialize(guest_group:, guests: [], reorderable: true, empty_message: nil, rsvp_tally: Guests::GroupRsvpTallies::Tally.new, hidden_member_count: 0, query_params: {})
    @guest_group = guest_group
    @guests = guests
    @reorderable = reorderable
    @rsvp_tally = rsvp_tally
    @hidden_member_count = hidden_member_count
    @query_params = query_params
    @empty_message = empty_message || (reorderable ? EMPTY_MESSAGE : STATIC_EMPTY_MESSAGE)
  end

  def view_template
    render Views::GuestGroups::Legend.new(guest_group: @guest_group, rsvp_tally: @rsvp_tally)

    TableBody(
      id:    self.class.body_dom_id(@guest_group),
      class: "border border-primary/30 [&>tr:first-child>td]:pt-4 [&:has(+[data-more-members])]:border-b-0",
      data:  (@reorderable ? sortable_list_data(@guest_group.id) : {})
    ) do
      @guests.each { |guest| render Views::Guests::Row.new(guest: guest, reorderable: @reorderable) }
      render Views::GuestGroups::PlaceholderRow.new(message: @empty_message) unless @hidden_member_count.positive?
    end

    render_more_members if @hidden_member_count.positive?
  end

  private

  def render_more_members
    render Views::GuestGroups::MoreMembers.new(guest_group: @guest_group, count: @hidden_member_count, query_params: @query_params)
  end
end
