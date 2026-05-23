# frozen_string_literal: true

class Views::EventSuppliers::Form < Views::Base
  def initialize(event_supplier:, supplier_categories:, sheet_mode: false, form_id: nil)
    @event_supplier      = event_supplier
    @supplier_categories = supplier_categories
    @sheet_mode          = sheet_mode
    @form_id             = form_id
  end

  def view_template
    form_attrs = {
      action:  form_url,
      method:  :post,
      enctype: "multipart/form-data",
      class:   "space-y-4"
    }
    form_attrs[:id]   = @form_id if @form_id
    form_attrs[:data] = {
      controller: "turbo-sheet",
      action:     "turbo:submit-end->turbo-sheet#closeOnSuccess"
    } if @sheet_mode

    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @event_supplier.persisted?

      FormField do
        FormFieldLabel(for: "event_supplier_name") { "Name" }
        Input(
          id:          "event_supplier_name",
          type:        :text,
          name:        "event_supplier[name]",
          value:       @event_supplier.name.to_s,
          placeholder: "Enter supplier name",
          required:    true
        )
        FormFieldError { @event_supplier.errors[:name].first }
      end

      FormField do
        FormFieldLabel { "Category" }
        Combobox(term: @event_supplier.supplier_category&.name) do
          ComboboxTrigger(placeholder: "Select a category")
          ComboboxPopover do
            ComboboxSearchInput(placeholder: "Search categories...")
            ComboboxList do
              @supplier_categories.each do |cat|
                ComboboxItem do
                  ComboboxRadio(
                    name:    "event_supplier[supplier_category_id]",
                    value:   cat.id.to_s,
                    checked: @event_supplier.supplier_category_id == cat.id
                  )
                  span(class: "truncate") { cat.name }
                end
              end
              ComboboxEmptyState { "No category found." }
            end
          end
        end
        FormFieldError { @event_supplier.errors[:supplier_category_id].first }
      end

      div(data: {
        controller: "booked-at-toggle",
        booked_at_toggle_today_value: Time.current.in_time_zone(@event_supplier.time_zone).to_date.to_s
      }) do
        div(class: "grid grid-cols-2 gap-4") do
          FormField do
            FormFieldLabel { "Status" }
            Select do
              SelectInput(
                name:  "event_supplier[status]",
                value: @event_supplier.status.to_s,
                id:    "event_supplier_status",
                data:  {
                  booked_at_toggle_target: "statusInput",
                  action:                  "change->booked-at-toggle#update"
                }
              )
              SelectTrigger do
                SelectValue(
                  placeholder: "Select status",
                  id:          "event_supplier_status"
                ) { @event_supplier.status&.humanize }
              end
              SelectContent(outlet_id: "event_supplier_status") do
                SelectGroup do
                  EventSupplier.statuses.each_key do |s|
                    SelectItem(value: s) { s.humanize }
                  end
                end
              end
            end
            FormFieldError { @event_supplier.errors[:status].first }
          end

          FormField do
            FormFieldLabel(for: "event_supplier_actual_cost") { "Actual Cost" }
            div(class: "flex items-center gap-2") do
              span(class: "text-sm text-muted-foreground") { currency_symbol_for(@event_supplier.currency) }
              Input(
                id:          "event_supplier_actual_cost",
                type:        :number,
                name:        "event_supplier[actual_cost]",
                value:       number_with_precision(@event_supplier.actual_cost, precision: 2),
                placeholder: "0.00",
                step:        "0.01",
                min:         "0"
              )
            end
            FormFieldError { @event_supplier.errors[:actual_cost].first }
          end
        end

        div(
          class:  "grid grid-cols-2 gap-4 mt-4",
          hidden: !@event_supplier.status_booked?,
          data:   { booked_at_toggle_target: "field" }
        ) do
          FormField do
            FormFieldLabel(for: "event_supplier_booked_at") { "Booked At" }
            Popover(options: { trigger: "click" }) do
              PopoverTrigger(class: "w-full") do
                Input(
                  type:            :string,
                  placeholder:     "Select a date",
                  id:              "event_supplier_booked_at",
                  name:            "event_supplier[booked_at]",
                  value:           @event_supplier.booked_at&.in_time_zone(@event_supplier.time_zone)&.to_date&.to_s,
                  disabled:        !@event_supplier.status_booked?,
                  data_controller: "ruby-ui--calendar-input"
                )
              end
              PopoverContent do
                Calendar(input_id: "#event_supplier_booked_at", selected_date: @event_supplier.booked_at&.in_time_zone(@event_supplier.time_zone)&.to_date)
              end
            end
            FormFieldError { @event_supplier.errors[:booked_at].first }
          end
        end
      end

      FormField do
        FormFieldLabel(for: "event_supplier_contract") { "Contract" }
        if @event_supplier.persisted? && @event_supplier.contract.attached?
          div(class: "mb-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(@event_supplier.contract, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground"
            ) { @event_supplier.contract.filename.to_s }
            span(class: "ml-2 text-xs") { "(replace below)" }
          end
        end
        Input(
          id:   "event_supplier_contract",
          type: :file,
          name: "event_supplier[contract]"
        )
        FormFieldError { @event_supplier.errors[:contract].first }
      end

      FormField do
        FormFieldLabel(for: "event_supplier_packages") { "Packages" }
        if @event_supplier.persisted? && @event_supplier.packages.attached?
          ul(class: "mb-2 space-y-1") do
            @event_supplier.packages.each do |pkg|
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
          id:       "event_supplier_packages",
          type:     :file,
          name:     "event_supplier[packages][]",
          multiple: true
        )
        FormFieldError { @event_supplier.errors[:packages].first }
      end

      render Views::Shared::PaymentTermsSection.new(
        payable:      @event_supplier,
        parent_param: "event_supplier"
      )

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url
    @event_supplier.persisted? ? event_supplier_path(@event_supplier) : event_suppliers_path
  end

  def submit_label
    @event_supplier.persisted? ? "Update Supplier" : "Add Supplier"
  end
end
