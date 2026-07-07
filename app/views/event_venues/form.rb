# frozen_string_literal: true

class Views::EventVenues::Form < Views::Base
  def initialize(event_venue:, available_roles:, sheet_mode: false, form_id: nil, return_to_show: false)
    @event_venue = event_venue
    @available_roles = available_roles
    @sheet_mode = sheet_mode
    @form_id = form_id
    @return_to_show = return_to_show
  end

  def view_template
    address = @event_venue.address || @event_venue.build_address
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

      input(type: :hidden, name: "event_venue[address_attributes][id]", value: address.id) if address.persisted?

      FormField do
        FormFieldLabel(for: "event_venue_address_line1") { "Address Line 1" }
        Input(id: "event_venue_address_line1", type: :text, name: "event_venue[address_attributes][line1]", value: address.line1.to_s, placeholder: "Street address", autocomplete: "organization")
        FormFieldError { address.errors[:line1].first }
      end

      FormField do
        FormFieldLabel(for: "event_venue_address_line2") { "Address Line 2" }
        Input(id: "event_venue_address_line2", type: :text, name: "event_venue[address_attributes][line2]", value: address.line2.to_s, placeholder: "Apt, suite, unit, etc.", autocomplete: "organization")
        FormFieldError { address.errors[:line2].first }
      end

      div(class: "grid grid-cols-3 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_city") { "City" }
          Input(id: "event_venue_city", type: :text, name: "event_venue[address_attributes][city]", value: address.city.to_s, placeholder: "City", autocomplete: "organization")
          FormFieldError { address.errors[:city].first }
        end

        FormField do
          FormFieldLabel(for: "event_venue_state") { "State / Province" }
          Input(id: "event_venue_state", type: :text, name: "event_venue[address_attributes][state]", value: address.state.to_s, placeholder: "State", autocomplete: "organization")
          FormFieldError { address.errors[:state].first }
        end

        FormField do
          FormFieldLabel(for: "event_venue_country") { "Country" }
          Input(id: "event_venue_country", type: :text, name: "event_venue[address_attributes][country]", value: address.country.to_s, placeholder: "Country", autocomplete: "organization")
          FormFieldError { address.errors[:country].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_venue_phone_number") { "Phone Number" }
          Input(id: "event_venue_phone_number", type: :tel, name: "event_venue[phone_number]", value: @event_venue.phone_number.to_s, placeholder: "+1 (555) 000-0000", autocomplete: "organization")
          FormFieldError { @event_venue.errors[:phone_number].first }
        end

        FormField do
          FormFieldLabel(for: "event_venue_website") { "Website" }
          Input(id: "event_venue_website", type: :text, name: "event_venue[website]", value: @event_venue.website.to_s, placeholder: "www.example.com", autocomplete: "organization")
          FormFieldError { @event_venue.errors[:website].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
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

      FormField do
        FormFieldLabel(for: "event_venue_actual_cost") { "Actual Cost" }
        div(class: "flex items-center gap-2") do
          span(class: "text-sm text-muted-foreground") { currency_symbol_for(@event_venue.currency) }
          Input(
            id:          "event_venue_actual_cost",
            type:        :number,
            name:        "event_venue[actual_cost]",
            value:       number_with_precision(@event_venue.actual_cost, precision: 2),
            placeholder: "0.00",
            step:        "0.01",
            min:         "0"
          )
        end
        FormFieldError { @event_venue.errors[:actual_cost].first }
      end

      if @event_venue.status_booked?
        FormField do
          FormFieldLabel(for: "event_venue_booked_at") { "Booked At" }
          Popover(options: { trigger: "click" }) do
            PopoverTrigger(class: "w-full") do
              Input(
                type:            :string,
                placeholder:     "Select a date",
                id:              "event_venue_booked_at",
                name:            "event_venue[booked_at]",
                value:           @event_venue.booked_at&.in_time_zone(@event_venue.time_zone)&.to_date&.to_s,
                data_controller: "ruby-ui--calendar-input"
              )
            end
            PopoverContent do
              Calendar(input_id: "#event_venue_booked_at", selected_date: @event_venue.booked_at&.in_time_zone(@event_venue.time_zone)&.to_date)
            end
          end
          FormFieldError { @event_venue.errors[:booked_at].first }
        end
      end

      FormField do
        FormFieldLabel(for: "event_venue_notes") { "Notes" }
        Textarea(id: "event_venue_notes", name: "event_venue[notes]", rows: "3") { @event_venue.notes.to_s }
        FormFieldError { @event_venue.errors[:notes].first }
      end

      FormField do
        FormFieldLabel(for: "event_venue_contract", class: "cursor-pointer") { "Contract" }
        if @event_venue.persisted? && @event_venue.contract.attached?
          div(class: "mb-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(@event_venue.contract, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground"
            ) { @event_venue.contract.filename.to_s }
            span(class: "ml-2 text-xs") { "(replace below)" }
          end
        end
        Input(
          id:   "event_venue_contract",
          type: :file,
          name: "event_venue[contract]"
        )
        FormFieldError { @event_venue.errors[:contract].first }
      end

      FormField do
        FormFieldLabel(for: "event_venue_packages", class: "cursor-pointer") { "Packages" }
        if @event_venue.persisted? && @event_venue.packages.attached?
          ul(class: "mb-2 space-y-1") do
            @event_venue.packages.each do |pkg|
              li(class: "text-sm text-muted-foreground") do
                a(
                  href:   rails_blob_path(pkg, disposition: :attachment),
                  target: "_blank",
                  class:  "underline hover:text-foreground"
                ) { pkg.filename.to_s }
              end
            end
          end
          p(class: "text-xs text-muted-foreground mb-2") { "Uploading new files adds to existing." }
        end
        Input(
          id:       "event_venue_packages",
          type:     :file,
          name:     "event_venue[packages][]",
          multiple: true
        )
        FormFieldError { @event_venue.errors[:packages].first }
      end

      render Views::Shared::PaymentTermsSection.new(
        payable:      @event_venue,
        parent_param: "event_venue"
      )

      render Views::Shared::ContactPersonsSection.new(
        contactable:  @event_venue,
        parent_param: "event_venue"
      )

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @event_venue.persisted? ? event_venue_path(@event_venue) : event_venues_path
  def submit_label = @event_venue.persisted? ? "Update Assignment" : "Assign Venue"

  def start_at_input_value
    time = @event_venue.start_at || @event_venue.event&.event_date
    time&.in_time_zone(@event_venue.time_zone)&.strftime("%Y-%m-%dT%H:%M").to_s
  end
end
