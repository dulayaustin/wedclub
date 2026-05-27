# frozen_string_literal: true

class Views::EventVenues::Index < Views::Base
  def initialize(event_venues:)
    @event_venues = event_venues
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Venues" }

        if @event_venues.size < 2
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
                  event_venue: current_event.event_venues.build,
                  venues: Venue.order(:name),
                  available_roles: available_roles,
                  sheet_mode: true,
                  form_id: "event-venue-add-form"
                )
              end
            end
          end
        end
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Role" }
            TableHead { "Venue" }
            TableHead { "Status" }
            TableHead { "Start" }
            TableHead { "End" }
            TableHead { "Cost" }
            TableHead { "Notes" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "event-venues-table-body") do
          if @event_venues.any?
            @event_venues.each do |ev|
              render Views::EventVenues::Row.new(event_venue: ev)
            end
          else
            render Views::EventVenues::EmptyRow.new
          end
        end
      end
    end
  end

  private

  def available_roles
    taken = @event_venues.map(&:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end
end
