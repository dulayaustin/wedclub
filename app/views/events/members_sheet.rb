# frozen_string_literal: true

class Views::Events::MembersSheet < Views::Base
  def initialize(event:)
    @event = event
  end

  def view_template(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Events::MembersList.frame_id(@event),
      src:      event_members_path(@event),
      title:    "Assign Team",
      &trigger
    )
  end
end
