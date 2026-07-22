# frozen_string_literal: true

class Views::EventVenues::Index < Views::Base
  def initialize(event_venues:)
    @event_venues = event_venues
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Venues" }

        render Views::EventVenues::AddButton.new(
          event: current_event,
          event_venues: @event_venues,
          available_roles: available_roles
        )
      end

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Role" }
            TableHead { "Venue" }
            TableHead { "Status" }
            TableHead { "Start" }
            TableHead { "End" }
            TableHead { "Cost" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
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
