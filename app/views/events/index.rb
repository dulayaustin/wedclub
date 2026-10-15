# frozen_string_literal: true

class Views::Events::Index < Views::Base
  def self.table_body_dom_id = "events-table-body"

  def initialize(events:)
    @events = events
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(
      title: "Events",
      subtitle: "Every wedding you're working on",
      actions: (method(:render_add_sheet) if current_business_owner?)
    ) do
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Event" }
            TableHead { "Date" }
            TableHead { "Team" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: self.class.table_body_dom_id) do
          if @events.any?
            @events.each { |event| render Views::Events::Row.new(event: event) }
          else
            render Views::Events::EmptyRow.new
          end
        end
      end
    end
  end

  private

  def render_add_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Events::Form.frame_id(Event.new),
      src:      new_event_path,
      title:    "Add Event"
    ) do
      SheetTrigger do
        Button(variant: :primary) { "Add Event" }
      end
    end
  end
end
