# frozen_string_literal: true

class Views::Guests::GroupSections < Views::Base
  def initialize(page:, reorderable: false, filtered: false, hidden_member_counts: {}, query_params: {})
    @page = page
    @reorderable = reorderable
    @filtered = filtered
    @hidden_member_counts = hidden_member_counts
    @query_params = query_params
  end

  def view_template
    @page.new_groups.each do |guest_group|
      render Views::GuestGroups::Section.new(
        guest_group: guest_group,
        guests:      @page.guests_in(guest_group.id),
        reorderable:         @reorderable,
        hidden_member_count: @hidden_member_counts.fetch(guest_group.id, 0),
        query_params:        @query_params,
        **empty_message_args
      )
    end
  end

  private

  def empty_message_args
    return {} unless @filtered

    { empty_message: "No guests in this group match this filter." }
  end
end
