# frozen_string_literal: true

class Views::EventVenues::AddButton < Views::Base
  def self.dom_id = "event-venues-add-button"

  def initialize(event_venues:)
    @event_venues = event_venues
  end

  def view_template
    div(id: self.class.dom_id) do
      next unless @event_venues.size < 2

      render Views::Shared::SheetFrame.new(
        frame_id: Views::EventVenues::Form.frame_id(EventVenue.new),
        src:      new_event_venue_path,
        title:    "Assign Venue"
      ) do
        SheetTrigger do
          Button(variant: :primary) { "Assign Venue" }
        end
      end
    end
  end
end
