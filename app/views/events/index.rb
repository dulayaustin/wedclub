# frozen_string_literal: true

class Views::Events::Index < Views::Base
  def initialize(events:)
    @events = events
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Events" }
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Date" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "events-table-body") do
          if @events.any?
            @events.each do |event|
              render Views::Events::EventRow.new(event: event)
            end
          else
            render Views::Events::EmptyRow.new
          end
        end
      end
    end
  end
end
