# frozen_string_literal: true

class Views::EventVenues::Index < Views::Base
  def self.table_body_dom_id = "event-venues-table-body"

  def initialize(event_venues:)
    @event_venues = event_venues
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Venues", actions: method(:render_add_button)) do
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
        TableBody(id: self.class.table_body_dom_id) do
          if @event_venues.any?
            @event_venues.each do |event_venue|
              render Views::EventVenues::Row.new(event_venue: event_venue)
            end
          else
            render Views::EventVenues::EmptyRow.new
          end
        end
      end
    end
  end

  private

  def render_add_button
    render Views::EventVenues::AddButton.new(
      event: current_event,
      event_venues: @event_venues,
      available_roles: available_roles
    )
  end

  def available_roles
    taken = @event_venues.map(&:role)
    EventVenue.roles.keys.reject { |role| taken.include?(role) }
  end
end
