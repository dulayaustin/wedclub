# frozen_string_literal: true

class Views::Shared::PaymentTermsFields < Views::Base
  AMOUNT_TYPES      = PaymentTerm.amount_types.keys.freeze
  OFFSET_UNITS      = PaymentTerm.offset_units.keys.freeze
  OFFSET_DIRECTIONS = PaymentTerm.offset_directions.keys.freeze
  ANCHORS           = PaymentTerm.anchors.keys.freeze

  def initialize(payment_term:, index:, parent_param:, payable:, available_anchors: ANCHORS)
    @payment_term      = payment_term
    @index             = index
    @parent_param      = parent_param
    @payable           = payable
    @available_anchors = available_anchors
  end

  def override_dom_id
    "#{@parent_param}_payment_terms_#{@index}_override_due_date"
  end

  def due_date_dom_id
    "#{@parent_param}_payment_terms_#{@index}_due_date"
  end

  def view_template
    row_attrs = {
      class: "rounded-md border p-3 space-y-2 bg-muted/30",
      data:  { nested_form_target: "row" }
    }
    row_attrs[:data][:persisted] = "true" if @payment_term.persisted?

    div(**row_attrs) do
      input(type: :hidden, name: field_name(:id), value: @payment_term.id) if @payment_term.persisted?
      input(
        type:  :hidden,
        name:  field_name(:_destroy),
        value: "0",
        data:  { nested_form_target: "destroy" }
      )

      div(class: "flex items-end gap-2") do
        div(class: "flex-1") do
          FormField do
            FormFieldLabel { "Description" }
            Input(
              type:        :text,
              name:        field_name(:description),
              value:       @payment_term.description.to_s,
              placeholder: "e.g. Reservation, Final payment"
            )
            FormFieldError { @payment_term.errors[:description].first }
          end
        end
        Button(
          type:    :button,
          variant: :ghost,
          size:    :sm,
          class:   "shrink-0",
          data:    { action: "click->nested-form#remove" }
        ) { "Remove" }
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
                data:        { amount_type_toggle_target: "amountValue" }
              )
            end
            FormFieldError { @payment_term.errors[:amount_value].first }
          end
        end
      end

      div(
        class: "space-y-2",
        data:  {
          controller:                                "due-date-override",
          due_date_override_event_date_value:        anchor_value(:event_date),
          due_date_override_booked_date_value:       anchor_value(:booked_date),
          due_date_override_booked_at_input_name_value: "#{@parent_param}[booked_at]"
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
              @available_anchors,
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
          Popover(options: { trigger: "click" }) do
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
    end
  end

  private

  def anchor_value(anchor)
    return nil unless @payable.respond_to?(:payment_terms_anchor_date)
    value = @payable.payment_terms_anchor_date(anchor)
    return nil if value.blank?
    zone = @payable.respond_to?(:time_zone) ? @payable.time_zone : nil
    (zone.present? && value.respond_to?(:in_time_zone) ? value.in_time_zone(zone) : value).to_date.to_s
  end

  def field_name(attr)
    "#{@parent_param}[payment_terms_attributes][#{@index}][#{attr}]"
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
