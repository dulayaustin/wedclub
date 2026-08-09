# frozen_string_literal: true

class Views::EventVenues::AddButton < Views::Base
  def self.dom_id = "event-venues-add-button"

  def initialize(event:, event_venues:, available_roles:)
    @event = event
    @event_venues = event_venues
    @available_roles = available_roles
  end

  def view_template
    div(id: self.class.dom_id) do
      next unless @event_venues.size < 2

      Sheet do
        SheetTrigger do
          Button(variant: :primary) { "Assign Venue" }
        end
        SheetContent(side: :right, class: "sm:max-w-lg") do
          SheetHeader do
            SheetTitle { "Assign Venue" }
          end
          SheetMiddle do
            render Views::EventVenues::Form.new(
              event_venue: @event.event_venues.build,
              available_roles: @available_roles,
              sheet_mode: true,
              form_id: Views::EventVenues::Form.dom_id(EventVenue.new)
            )
          end
        end
      end
    end
  end
end
