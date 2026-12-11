# frozen_string_literal: true

class Views::Guests::GroupSections < Views::Base
  def initialize(page:, reorderable: false, rsvp_filter: "all")
    @page = page
    @reorderable = reorderable
    @rsvp_filter = rsvp_filter
  end

  def view_template
    @page.new_groups.each do |guest_group|
      render Views::GuestGroups::Section.new(
        guest_group: guest_group,
        guests:      @page.guests_in(guest_group.id),
        reorderable: @reorderable,
        **empty_message_args
      )
    end
  end

  private

  def empty_message_args
    return {} if @rsvp_filter == "all"

    { empty_message: "No guests in this group match this filter." }
  end
end
