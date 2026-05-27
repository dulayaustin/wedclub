# frozen_string_literal: true

class Views::EventVenues::AddButton < Views::Base
  def initialize(event:, event_venues:, venues:, available_roles:)
    @event = event
    @event_venues = event_venues
    @venues = venues
    @available_roles = available_roles
  end

  def view_template
    div(id: "event-venues-add-button") do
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
              venues: @venues,
              available_roles: @available_roles,
              sheet_mode: true,
              form_id: "event-venue-add-form"
            )
          end
        end
      end
    end
  end
end
