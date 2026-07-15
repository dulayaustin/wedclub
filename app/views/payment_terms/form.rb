# frozen_string_literal: true

class Views::PaymentTerms::Form < Views::Base
  AMOUNT_TYPES      = PaymentTerm.amount_types.keys.freeze
  OFFSET_UNITS      = PaymentTerm.offset_units.keys.freeze
  OFFSET_DIRECTIONS = PaymentTerm.offset_directions.keys.freeze
  ANCHORS           = PaymentTerm.anchors.keys.freeze

  def initialize(payment_term:, payable:, form_id:)
    @payment_term = payment_term
    @payable      = payable
    @form_id      = form_id
  end

  def view_template
    div(class: "space-y-4") do
      render Views::Shared::PayableSummary.new(payable: @payable)

      Form(
        action: form_url,
        method: :post,
        id:     @form_id,
        class:  "space-y-4",
        data:   {
          controller:                             "turbo-dialog payment-terms-remaining",
          action:                                 "turbo:submit-end->turbo-dialog#closeOnSuccess",
          payment_terms_remaining_base_value:      remaining_base,
          payment_terms_remaining_symbol_value:    currency_spec[:symbol],
          payment_terms_remaining_precision_value: currency_spec[:precision],
          payment_terms_remaining_separator_value: currency_spec[:separator],
          payment_terms_remaining_delimiter_value: currency_spec[:delimiter]
        }
      ) do
        input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
        input(type: :hidden, name: "_method", value: "patch") if @payment_term.persisted?

        # Carries the payable total so amount-type-toggle can compute the amount from a
        # percentage (it reads `input[name$="[actual_cost]"]`). Not permitted, never saved.
        input(type: :hidden, name: "payment_term[actual_cost]", value: @payable.actual_cost.to_s)

        FormField do
          FormFieldLabel(for: "#{@form_id}_description") { "Description" }
          Input(
            id:          "#{@form_id}_description",
            type:        :text,
            name:        field_name(:description),
            value:       @payment_term.description.to_s,
            placeholder: "e.g. DP, Reservation, 2nd payment, Final payment"
          )
          FormFieldError { @payment_term.errors[:description].first }
        end

        div(data: { controller: "amount-type-toggle" }, class: "flex gap-2") do
          div(class: "flex-1") do
            FormField do
              FormFieldLabel { "Type" }
              native_select(
                field_name(:amount_type),
                AMOUNT_TYPES,
                @payment_term.amount_type,
                data: {
                  amount_type_toggle_target: "amountType",
                  action:                    "change->amount-type-toggle#toggle"
                }
              )
              FormFieldError { @payment_term.errors[:amount_type].first }
            end
          end

          div(
            class:  "flex-1",
            data:   { amount_type_toggle_target: "percentageField" },
            hidden: !@payment_term.amount_type_percentage?
          ) do
            FormField do
              FormFieldLabel { "Percentage (%)" }
              Input(
                type:        :number,
                name:        field_name(:percentage),
                value:       @payment_term.percentage.to_s,
                placeholder: "0",
                step:        "1",
                min:         "1",
                max:         "100",
                disabled:    !@payment_term.amount_type_percentage?,
                data:        {
                  amount_type_toggle_target: "percentageInput",
                  action:                    "input->amount-type-toggle#recompute"
                }
              )
              FormFieldError { @payment_term.errors[:percentage].first }
            end
          end

          div(class: "flex-1") do
            FormField do
              FormFieldLabel { "Amount" }
              div(class: "flex items-center gap-2") do
                span(class: "text-sm text-muted-foreground") { currency_symbol_for(@payable.currency) }
                Input(
                  type:        :number,
                  name:        field_name(:amount_value),
                  value:       number_with_precision(@payment_term.amount_value, precision: 2),
                  placeholder: "0.00",
                  step:        "0.01",
                  min:         "0",
                  readonly:    @payment_term.amount_type_percentage?,
                  aria:        { disabled: @payment_term.amount_type_percentage? },
                  data:        {
                    amount_type_toggle_target:     "amountValue",
                    payment_terms_remaining_target: "amount",
                    action:                        "input->payment-terms-remaining#recompute"
                  }
                )
              end
              FormFieldError { @payment_term.errors[:amount_value].first }
            end
          end
        end

        div(class: "flex items-center gap-1") do
          span(class: "text-xs #{remaining_color_class(initial_remaining_display)}", data: { payment_terms_remaining_target: "output" }) do
            plain "Remaining: "
            plain format_currency(initial_remaining_display, currency: @payable.currency)
          end
          remaining_info_tooltip
        end

        div(
          class: "space-y-2",
          data:  {
            controller:                                   "due-date-override",
            due_date_override_event_date_value:           anchor_value(:event_date),
            due_date_override_booked_date_value:          anchor_value(:booked_date),
            due_date_override_booked_at_input_name_value: ""
          }
        ) do
          div(
            class:  "grid grid-cols-4 gap-2",
            data:   { due_date_override_target: "autoFields" },
            hidden: @payment_term.due_date_overridden?
          ) do
            FormField do
              FormFieldLabel { "Number" }
              Input(
                type:  :number,
                name:  field_name(:offset_value),
                value: @payment_term.offset_value.to_s,
                min:   "0",
                step:  "1",
                data:  {
                  due_date_override_target: "offsetValue",
                  action:                   "input->due-date-override#recompute"
                }
              )
              FormFieldError { @payment_term.errors[:offset_value].first }
            end

            FormField do
              FormFieldLabel { "Unit" }
              native_select(
                field_name(:offset_unit),
                OFFSET_UNITS,
                @payment_term.offset_unit,
                data: {
                  due_date_override_target: "offsetUnit",
                  action:                   "change->due-date-override#recompute"
                }
              )
              FormFieldError { @payment_term.errors[:offset_unit].first }
            end

            FormField do
              FormFieldLabel { "Direction" }
              native_select(
                field_name(:offset_direction),
                OFFSET_DIRECTIONS,
                @payment_term.offset_direction,
                data: {
                  due_date_override_target: "offsetDirection",
                  action:                   "change->due-date-override#recompute"
                }
              )
              FormFieldError { @payment_term.errors[:offset_direction].first }
            end

            FormField do
              FormFieldLabel { "Anchor" }
              native_select(
                field_name(:anchor),
                ANCHORS,
                @payment_term.anchor,
                data: {
                  due_date_override_target: "anchor",
                  action:                   "change->due-date-override#recompute"
                }
              )
              FormFieldError { @payment_term.errors[:anchor].first }
            end
          end

          div(class: "flex items-center gap-2") do
            Checkbox(
              id:      override_dom_id,
              checked: @payment_term.due_date_overridden?,
              data:    {
                due_date_override_target: "checkbox",
                action:                   "change->due-date-override#toggle"
              }
            )
            FormFieldLabel(for: override_dom_id) { "Customize due date" }
          end

          FormField do
            FormFieldLabel(for: due_date_dom_id) { "Due date" }
            input(type: :hidden, name: field_name(:due_date), value: "")
            # `portal: true` renders the calendar in <body> so it is not clipped by the
            # modal's overflow/transform (see ruby-ui--popover controller).
            Popover(options: { trigger: "click", portal: true }) do
              PopoverTrigger(class: "w-full") do
                Input(
                  type:        :string,
                  placeholder: "Select a date",
                  id:          due_date_dom_id,
                  name:        field_name(:due_date),
                  value:       @payment_term.due_date&.to_date&.to_s,
                  disabled:    !@payment_term.due_date_overridden?,
                  data:        {
                    controller:               "ruby-ui--calendar-input",
                    due_date_override_target: "input"
                  }
                )
              end
              PopoverContent do
                Calendar(input_id: "##{due_date_dom_id}", selected_date: @payment_term.due_date&.to_date)
              end
            end
            FormFieldError { @payment_term.errors[:due_date].first }
          end
        end

        Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
      end
    end
  end

  private

  def override_dom_id = "#{@form_id}_override_due_date"
  def due_date_dom_id = "#{@form_id}_due_date"

  def currency_spec
    @currency_spec ||= currency_format_options(@payable.currency)
  end

  # Actual cost minus every sibling term, so the live figure reflects what's
  # unallocated before the amount being entered here is subtracted.
  def remaining_base
    allocated = @payable.payment_terms.reject { |t| t == @payment_term }
                        .sum { |t| t.absolute_amount.to_f }
    @payable.actual_cost.to_f - allocated
  end

  # Server-rendered fallback (JS overwrites on connect): base minus this term's
  # current amount, matching what the controller computes for the initial value.
  def initial_remaining_display
    remaining_base - @payment_term.absolute_amount.to_f
  end

  def submit_label
    @payment_term.persisted? ? "Save Payment Term" : "Add Payment Term"
  end

  def form_url
    if @payment_term.persisted?
      payment_term_path(@payment_term)
    elsif @payable.is_a?(EventVenue)
      event_venue_payment_terms_path(@payable)
    elsif @payable.is_a?(EventSupplier)
      event_supplier_payment_terms_path(@payable)
    end
  end

  def anchor_value(anchor)
    return nil unless @payable.respond_to?(:payment_terms_anchor_date)
    value = @payable.payment_terms_anchor_date(anchor)
    return nil if value.blank?
    zone = @payable.respond_to?(:time_zone) ? @payable.time_zone : nil
    (zone.present? && value.respond_to?(:in_time_zone) ? value.in_time_zone(zone) : value).to_date.to_s
  end

  def field_name(attr)
    "payment_term[#{attr}]"
  end

  def native_select(name, options, selected, **extra_attrs)
    select(
      name:  name,
      class: "flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs",
      **extra_attrs
    ) do
      options.each do |value|
        option_attrs = { value: value }
        option_attrs[:selected] = true if value.to_s == selected.to_s
        option(**option_attrs) { value.humanize }
      end
    end
  end
end
