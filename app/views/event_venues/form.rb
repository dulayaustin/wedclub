# frozen_string_literal: true

class Views::EventVenues::Form < Views::Base
  def initialize(event_venue:, venues:, available_roles:, venue: nil, sheet_mode: false, form_id: nil)
    @event_venue = event_venue
    @venue = venue || Venue.new
    @venues = venues
    @available_roles = available_roles
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, enctype: "multipart/form-data", class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @event_venue.persisted?

      div(data: { controller: "venue-details", action: "change->venue-details#update keydown.enter->venue-details#handleEnter input->venue-details#handleSearchInput" }) do
        input(type: :hidden, name: "new_venue_mode", value: @venue.errors.any? ? "1" : "0")
        FormField do
          FormFieldLabel { "Venue" }
          Combobox(term: @event_venue.venue&.name) do
            ComboboxTrigger(placeholder: "Select a venue")
            ComboboxPopover do
              ComboboxSearchInput(placeholder: "Search venues...")
              ComboboxList do
                @venues.each do |venue|
                  ComboboxItem do
                    ComboboxRadio(
                      name: "event_venue[venue_id]",
                      value: venue.id.to_s,
                      checked: @event_venue.venue_id == venue.id,
                      data: {
                        venue_name:          venue.name,
                        venue_type:          venue.venue_type&.humanize,
                        venue_address_line1: venue.address_line1.to_s,
                        venue_address_line2: venue.address_line2.to_s,
                        venue_city:          venue.city.to_s,
                        venue_state:         venue.state.to_s,
                        venue_country:       venue.country.to_s,
                        venue_phone:         venue.phone_number.to_s,
                        venue_website:       venue.website.to_s
                      }
                    )
                    span(class: "truncate") { venue.name }
                  end
                end
                ComboboxEmptyState do
                  p(class: "text-muted-foreground") { "No venue found. Press Enter to add it." }
                end
              end
            end
          end
          FormFieldError { @event_venue.errors[:venue_id].first }
        end

        # Read-only details panel — shown when an existing venue is selected
        div(
          data: { venue_details_target: "panel" },
          class: "hidden mt-3 p-4 rounded-lg border bg-muted/50 space-y-2 text-sm"
        ) do
          div(class: "grid grid-cols-2 gap-x-4 gap-y-2") do
            div do
              span(class: "font-medium text-muted-foreground") { "Name" }
              p(data: { venue_details_target: "name" }) { }
            end
            div do
              span(class: "font-medium text-muted-foreground") { "Type" }
              p(data: { venue_details_target: "type" }) { }
            end
            div(class: "col-span-2") do
              span(class: "font-medium text-muted-foreground") { "Address" }
              p(data: { venue_details_target: "addressLine1" }) { }
              p(data: { venue_details_target: "addressLine2" }) { }
              p(data: { venue_details_target: "cityStateCountry" }) { }
            end
            div do
              span(class: "font-medium text-muted-foreground") { "Phone" }
              p(data: { venue_details_target: "phone" }) { }
            end
            div do
              span(class: "font-medium text-muted-foreground") { "Website" }
              p(data: { venue_details_target: "website" }) { }
            end
          end
        end

        # New venue creation panel — shown when no venue is found in the combobox
        new_venue_panel_class = @venue.errors.any? ? "mt-3 p-4 rounded-lg border space-y-4" : "hidden mt-3 p-4 rounded-lg border space-y-4"
        div(
          data: { venue_details_target: "newVenuePanel" },
          class: new_venue_panel_class
        ) do
          p(class: "text-sm font-medium") { "New Venue" }

          div(class: "grid grid-cols-2 gap-4") do
            FormField do
              FormFieldLabel(for: "venue_name") { "Name" }
              Input(
                id: "venue_name",
                type: :text,
                name: "venue[name]",
                value: @venue.name.to_s,
                placeholder: "Enter venue name",
                autocomplete: "organization",
                data: { venue_details_target: "newVenueName" }
              )
              FormFieldError { @venue.errors[:name].first }
            end

            FormField do
              FormFieldLabel { "Type" }
              Select do
                SelectInput(name: "venue[venue_type]", value: @venue.venue_type.to_s, id: "venue_venue_type")
                SelectTrigger do
                  SelectValue(placeholder: "Select venue type", id: "venue_venue_type") { @venue.venue_type&.humanize }
                end
                SelectContent(outlet_id: "venue_venue_type") do
                  SelectGroup do
                    Venue.venue_types.each_key do |type|
                      SelectItem(value: type) { type.humanize }
                    end
                  end
                end
              end
              FormFieldError { @venue.errors[:venue_type].first }
            end
          end

          FormField do
            FormFieldLabel(for: "venue_address_line1") { "Address Line 1" }
            Input(id: "venue_address_line1", type: :text, name: "venue[address_line1]", value: @venue.address_line1.to_s, placeholder: "Street address", autocomplete: "organization")
            FormFieldError { @venue.errors[:address_line1].first }
          end

          FormField do
            FormFieldLabel(for: "venue_address_line2") { "Address Line 2" }
            Input(id: "venue_address_line2", type: :text, name: "venue[address_line2]", value: @venue.address_line2.to_s, placeholder: "Apt, suite, unit, etc.", autocomplete: "organization")
            FormFieldError { @venue.errors[:address_line2].first }
          end

          div(class: "grid grid-cols-3 gap-4") do
            FormField do
              FormFieldLabel(for: "venue_city") { "City" }
              Input(id: "venue_city", type: :text, name: "venue[city]", value: @venue.city.to_s, placeholder: "City", autocomplete: "organization")
              FormFieldError { @venue.errors[:city].first }
            end

            FormField do
              FormFieldLabel(for: "venue_state") { "State / Province" }
              Input(id: "venue_state", type: :text, name: "venue[state]", value: @venue.state.to_s, placeholder: "State", autocomplete: "organization")
              FormFieldError { @venue.errors[:state].first }
            end

            FormField do
              FormFieldLabel(for: "venue_country") { "Country" }
              Input(id: "venue_country", type: :text, name: "venue[country]", value: @venue.country.to_s, placeholder: "Country", autocomplete: "organization")
              FormFieldError { @venue.errors[:country].first }
            end
          end

          div(class: "grid grid-cols-2 gap-4") do
            FormField do
              FormFieldLabel(for: "venue_phone_number") { "Phone Number" }
              Input(id: "venue_phone_number", type: :tel, name: "venue[phone_number]", value: @venue.phone_number.to_s, placeholder: "+1 (555) 000-0000", autocomplete: "organization")
              FormFieldError { @venue.errors[:phone_number].first }
            end

            FormField do
              FormFieldLabel(for: "venue_website") { "Website" }
              Input(id: "venue_website", type: :url, name: "venue[website]", value: @venue.website.to_s, placeholder: "https://example.com", autocomplete: "organization")
              FormFieldError { @venue.errors[:website].first }
            end
          end
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel { "Role" }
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

      div(data: { controller: "booked-at-toggle" }) do
        div(class: "grid grid-cols-2 gap-4") do
          FormField do
            FormFieldLabel { "Status" }
            Select do
              SelectInput(
                name:  "event_venue[status]",
                value: @event_venue.status.to_s,
                id:    "event_venue_status",
                data:  {
                  booked_at_toggle_target: "statusInput",
                  action:                  "change->booked-at-toggle#update"
                }
              )
              SelectTrigger do
                SelectValue(
                  placeholder: "Select status",
                  id:          "event_venue_status"
                ) { @event_venue.status&.humanize }
              end
              SelectContent(outlet_id: "event_venue_status") do
                SelectGroup do
                  EventVenue.statuses.each_key do |s|
                    SelectItem(value: s) { s.humanize }
                  end
                end
              end
            end
            FormFieldError { @event_venue.errors[:status].first }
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
        end

        div(
          class:  "grid grid-cols-2 gap-4 mt-4",
          hidden: !@event_venue.status_booked?,
          data:   { booked_at_toggle_target: "field" }
        ) do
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
                  disabled:        !@event_venue.status_booked?,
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
      end

      FormField do
        FormFieldLabel(for: "event_venue_notes") { "Notes" }
        Textarea(id: "event_venue_notes", name: "event_venue[notes]", rows: "3") { @event_venue.notes.to_s }
        FormFieldError { @event_venue.errors[:notes].first }
      end

      FormField do
        FormFieldLabel(for: "event_venue_contract") { "Contract" }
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
        FormFieldLabel(for: "event_venue_packages") { "Packages" }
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
