# frozen_string_literal: true

class Views::Events::Row < Views::Base
  def self.dom_id(event) = "event-row-#{event.id}"

  def initialize(event:)
    @event = event
  end

  def view_template
    TableRow(
      id:    self.class.dom_id(@event),
      class: "cursor-pointer",
      aria:  { current: (current? ? "true" : nil) },
      data:  {
        state:              ("selected" if current?),
        controller:         "row-link",
        action:             "click->row-link#navigate",
        row_link_url_value: event_path(@event)
      }
    ) do
      TableCell do
        div(class: "flex flex-wrap items-center gap-2") do
          Link(
            href:    event_path(@event),
            variant: :ghost,
            class:   "font-medium px-0 md:px-4 whitespace-normal md:whitespace-nowrap text-left"
          ) { @event.title }
          Badge(variant: :sky) { "Viewing" } if current?
        end
      end
      TableCell do
        Text(size: "2", weight: "muted") { event_date_label }
      end
      TableCell do
        Text(size: "2", weight: "muted") { team_label }
      end
      TableCell(class: "text-right") do
        render(Views::Events::MembersSheet.new(event: @event)) { icon_trigger } if current_business_owner?
      end
    end
  end

  private

  def current?
    current_event&.id == @event.id
  end

  def event_date_label
    @event.event_date ? format_event_date(@event.event_date, zone: @event.time_zone) : "No date yet"
  end

  def team_label
    members = @event.members
    members.any? ? members.map(&:full_name).sort.join(", ") : "Unassigned"
  end

  def icon_trigger
    SheetTrigger do
      Tooltip do
        TooltipTrigger do
          Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Assign team" }) do
            heroicon "user-group", variant: :outline, options: { class: "size-4" }
          end
        end
        TooltipContent { "Assign team" }
      end
    end
  end
end
