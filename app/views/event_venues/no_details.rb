# frozen_string_literal: true

class Views::EventVenues::NoDetails < Views::Base
  def initialize(event:, role:)
    @event = event
    @role = role
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "#{@role.humanize} Venue") do
      div(class: "flex flex-col items-center justify-center gap-3 rounded-lg border border-dashed py-16 text-center") do
        heroicon "map-pin", variant: :outline, options: { class: "size-8 text-muted-foreground" }
        p(class: "text-muted-foreground") { "No details yet." }

        Sheet do
          SheetTrigger do
            Button(variant: :primary) { "Add #{@role.humanize} details" }
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Assign #{@role.humanize} Venue" }
            end
            SheetMiddle do
              render Views::EventVenues::Form.new(
                event_venue: @event.event_venues.build(role: @role),
                available_roles: [ @role ],
                sheet_mode: true,
                form_id: Views::EventVenues::Form.dom_id(EventVenue.new),
                return_to_show: true
              )
            end
          end
        end
      end
    end
  end
end
