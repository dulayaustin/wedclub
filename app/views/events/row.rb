# frozen_string_literal: true

class Views::Events::Row < Views::Base
  def initialize(event:)
    @event = event
  end

  def view_template
    TableRow(id: "event-row-#{@event.id}") do
      TableCell { @event.title }
      TableCell { format_event_date(@event.event_date, zone: @event.time_zone).presence || "—" }
      TableCell do
        div(class: "flex items-center gap-2") do
          Link(href: event_path(@event), variant: :outline, size: :sm) { "Select" }

          Sheet do
            SheetTrigger do
              Button(variant: :ghost, size: :sm) { "Edit" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Event" }
              end
              SheetMiddle do
                render Views::Events::Form.new(
                  event: @event,
                  sheet_mode: true,
                  form_id: "event-edit-form-#{@event.id}"
                )
              end
            end
          end
        end
      end
    end
  end
end
