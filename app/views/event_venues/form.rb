# frozen_string_literal: true

class Views::EventVenues::Form < Views::Base
  def self.dom_id(event_venue)
    event_venue.persisted? ? "event-venue-edit-form-#{event_venue.id}" : "event-venue-add-form"
  end

  def self.frame_id(event_venue) = "#{dom_id(event_venue)}-frame"

  def initialize(event_venue:, available_roles:, sheet_mode: false, form_id: nil, return_to_show: false)
    @event_venue = event_venue
    @available_roles = available_roles
    @sheet_mode = sheet_mode
    @form_id = form_id
    @return_to_show = return_to_show
  end

  def view_template
    form_attrs = { action: form_url, method: :post, enctype: "multipart/form-data", class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @event_venue.persisted?
      input(type: :hidden, name: "return_to", value: "venue", autocomplete: "off") if @return_to_show

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_name", required: true) { "Name" }
          Input(
            id: "event_venue_name",
            type: :text,
            name: "event_venue[name]",
            value: @event_venue.name.to_s,
            placeholder: "Enter venue name",
            autocomplete: "organization",
            required: true
          )
          FormFieldError { @event_venue.errors[:name].first }
        end

        FormField do
          FormFieldLabel(required: true) { "Type" }
          Select do
            SelectInput(name: "event_venue[venue_type]", value: @event_venue.venue_type.to_s, id: "event_venue_venue_type")
            SelectTrigger do
              SelectValue(placeholder: "Select venue type", id: "event_venue_venue_type") { @event_venue.venue_type&.humanize }
            end
            SelectContent(outlet_id: "event_venue_venue_type") do
              SelectGroup do
                EventVenue.venue_types.each_key do |type|
                  SelectItem(value: type) { type.humanize }
                end
              end
            end
          end
          FormFieldError { @event_venue.errors[:venue_type].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_actual_cost", required: @event_venue.persisted?) { "Actual Cost" }
          div(class: "flex items-center gap-2") do
            span(class: "text-sm text-muted-foreground") { currency_symbol_for(@event_venue.currency) }
            Input(
              id:          "event_venue_actual_cost",
              type:        :number,
              name:        "event_venue[actual_cost]",
              value:       number_with_precision(@event_venue.actual_cost, precision: 2),
              placeholder: "0.00",
              step:        "0.01",
              min:         "0",
              required:    @event_venue.persisted?
            )
          end
          FormFieldError { @event_venue.errors[:actual_cost].first }
        end

        if role_fixed?
          fixed_role_field
        else
          role_field
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_start_at") { "Start Time" }
          Input(
            id: "event_venue_start_at",
            type: "datetime-local",
            name: "event_venue[start_at]",
            value: start_at_input_value
          )
          FormFieldError { @event_venue.errors[:start_at].first }
        end

        FormField do
          FormFieldLabel(for: "event_venue_end_at") { "End Time" }
          Input(
            id: "event_venue_end_at",
            type: "datetime-local",
            name: "event_venue[end_at]",
            value: @event_venue.end_at&.in_time_zone(@event_venue.time_zone)&.strftime("%Y-%m-%dT%H:%M").to_s
          )
          FormFieldError { @event_venue.errors[:end_at].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_website") { "Website" }
          Input(id: "event_venue_website", type: :text, name: "event_venue[website]", value: @event_venue.website.to_s, placeholder: "www.example.com", autocomplete: "organization")
          FormFieldError { @event_venue.errors[:website].first }
        end

        if @event_venue.status_booked?
          FormField do
            FormFieldLabel(for: "event_venue_booked_at", required: true) { "Booked At" }
            Input(
              id:    "event_venue_booked_at",
              type:  :date,
              name:  "event_venue[booked_at]",
              value: @event_venue.booked_at&.in_time_zone(@event_venue.time_zone)&.to_date&.to_s
            )
            FormFieldError { @event_venue.errors[:booked_at].first }
          end
        end
      end

      render Views::Shared::AddressSection.new(
        addressable:  @event_venue,
        parent_param: "event_venue"
      )

      FormField do
        FormFieldLabel(for: "event_venue_notes") { "Notes" }
        Textarea(id: "event_venue_notes", name: "event_venue[notes]", rows: "3") { @event_venue.notes.to_s }
        FormFieldError { @event_venue.errors[:notes].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @event_venue.persisted? ? event_venue_path(@event_venue) : event_venues_path
  def submit_label = @event_venue.persisted? ? "Update Assignment" : "Assign Venue"

  def role_fixed? = @return_to_show || @event_venue.persisted?

  def fixed_role_field
    FormField do
      FormFieldLabel(for: "event_venue_role_display") { "Role" }
      input(type: :hidden, name: "event_venue[role]", value: @event_venue.role.to_s, autocomplete: "off") if @event_venue.new_record?
      Input(id: "event_venue_role_display", type: :text, value: @event_venue.role&.humanize.to_s, disabled: true)
      FormFieldError { @event_venue.errors[:role].first }
    end
  end

  def role_field
    FormField do
      FormFieldLabel(required: true) { "Role" }
      Select do
        SelectInput(name: "event_venue[role]", value: @event_venue.role.to_s, id: "event_venue_role")
        SelectTrigger do
          SelectValue(placeholder: "Select a role", id: "event_venue_role") { @event_venue.role&.humanize }
        end
        SelectContent(outlet_id: "event_venue_role") do
          SelectGroup do
            @available_roles.each do |role|
              SelectItem(value: role) { role.humanize }
            end
          end
        end
      end
      FormFieldError { @event_venue.errors[:role].first }
    end
  end

  def start_at_input_value
    time = @event_venue.start_at || @event_venue.event&.event_date
    time&.in_time_zone(@event_venue.time_zone)&.strftime("%Y-%m-%dT%H:%M").to_s
  end
end
