# frozen_string_literal: true

class Views::EventVenues::NoDetails < Views::Base
  def initialize(role:)
    @role = role
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "#{@role.humanize} Venue") do
      div(class: "flex flex-col items-center justify-center gap-3 rounded-lg border border-dashed py-16 text-center") do
        heroicon "map-pin", variant: :outline, options: { class: "size-8 text-muted-foreground" }
        p(class: "text-muted-foreground") { "No details yet." }

        unless limited_access?
          render Views::Shared::SheetFrame.new(
            frame_id: Views::EventVenues::Form.frame_id(EventVenue.new),
            src:      new_event_venue_path(role: @role, return_to: "venue"),
            title:    "Assign #{@role.humanize} Venue"
          ) do
            SheetTrigger do
              Button(variant: :primary) { "Add #{@role.humanize} details" }
            end
          end
        end
      end
    end
  end
end
