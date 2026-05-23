# frozen_string_literal: true

class Views::Events::Form < Views::Base
  def initialize(event:, sheet_mode: false, form_id: nil)
    @event = event
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @event.persisted?
      input(type: :hidden, name: "event[time_zone]", value: (@event.time_zone.presence || "Asia/Manila"))

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_title") { "Event Name" }
          Input(id: "event_title", type: :text, name: "event[title]", value: @event.title.to_s, required: true)
          FormFieldError { @event.errors[:title].first }
        end

        FormField do
          FormFieldLabel(for: "event_event_date") { "Event Date" }
          Popover(options: { trigger: "click" }) do
            PopoverTrigger(class: "w-full") do
              Input(
                type: :string,
                placeholder: "Select a date",
                id: "event_event_date",
                name: "event[event_date]",
                value: @event.event_date&.in_time_zone(@event.time_zone)&.to_date&.to_s,
                data_controller: "ruby-ui--calendar-input"
              )
            end
            PopoverContent do
              Calendar(input_id: "#event_event_date", selected_date: @event.event_date&.in_time_zone(@event.time_zone)&.to_date)
            end
          end
          FormFieldError { @event.errors[:event_date].first }
        end
      end

      FormField do
        FormFieldLabel(for: "event_theme") { "Theme" }
        Input(id: "event_theme", type: :text, name: "event[theme]", value: @event.theme.to_s)
        FormFieldError { @event.errors[:theme].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @event.persisted? ? event_path(@event) : events_path
  def submit_label = @event.persisted? ? "Save Changes" : "Create Event"
end
