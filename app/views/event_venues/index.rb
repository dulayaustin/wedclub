# frozen_string_literal: true

class Views::EventVenues::Index < Views::Base
  def self.table_body_dom_id = "event-venues-table-body"

  def initialize(event_venues:, sort:)
    @event_venues = event_venues
    @sort         = sort
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Venues", actions: (method(:render_add_button) unless limited_access?)) do
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            sortable_head("Role", "role")
            sortable_head("Venue", "name")
            sortable_head("Status", "status")
            sortable_head("Start", "start_at")
            sortable_head("End", "end_at")
            unless limited_access?
              sortable_head("Cost", "cost")
              TableHead(class: "w-px") do
                span(class: "sr-only") { "Actions" }
              end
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

  def sortable_head(label, column)
    render Views::Shared::SortableTableHead.new(
      label:  label,
      column: column,
      sort:   @sort,
      href:   sort_path(column)
    )
  end

  def sort_path(column)
    event_venues_path(@sort.next_query_params_for(column))
  end

  def render_add_button
    render Views::EventVenues::AddButton.new(event_venues: @event_venues)
  end
end
