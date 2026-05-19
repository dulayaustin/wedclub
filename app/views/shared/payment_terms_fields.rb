# frozen_string_literal: true

class Views::Shared::PaymentTermsFields < Views::Base
  AMOUNT_TYPES      = PaymentTerm.amount_types.keys.freeze
  OFFSET_UNITS      = PaymentTerm.offset_units.keys.freeze
  OFFSET_DIRECTIONS = PaymentTerm.offset_directions.keys.freeze
  ANCHORS           = PaymentTerm.anchors.keys.freeze

  def initialize(payment_term:, index:, parent_param:, available_anchors: ANCHORS)
    @payment_term      = payment_term
    @index             = index
    @parent_param      = parent_param
    @available_anchors = available_anchors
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

      div(class: "grid grid-cols-2 gap-2") do
        FormField do
          FormFieldLabel { "Type" }
          native_select(field_name(:amount_type), AMOUNT_TYPES, @payment_term.amount_type)
          FormFieldError { @payment_term.errors[:amount_type].first }
        end

        FormField do
          FormFieldLabel { "Amount" }
          Input(
            type:        :number,
            name:        field_name(:amount_value),
            value:       @payment_term.amount_value.to_s,
            placeholder: "0.00",
            step:        "0.01",
            min:         "0"
          )
          FormFieldError { @payment_term.errors[:amount_value].first }
        end
      end

      div(class: "grid grid-cols-4 gap-2") do
        FormField do
          FormFieldLabel { "In" }
          Input(
            type:  :number,
            name:  field_name(:offset_value),
            value: @payment_term.offset_value.to_s,
            min:   "0",
            step:  "1"
          )
          FormFieldError { @payment_term.errors[:offset_value].first }
        end

        FormField do
          FormFieldLabel { "Unit" }
          native_select(field_name(:offset_unit), OFFSET_UNITS, @payment_term.offset_unit)
          FormFieldError { @payment_term.errors[:offset_unit].first }
        end

        FormField do
          FormFieldLabel { "Direction" }
          native_select(field_name(:offset_direction), OFFSET_DIRECTIONS, @payment_term.offset_direction)
          FormFieldError { @payment_term.errors[:offset_direction].first }
        end

        FormField do
          FormFieldLabel { "Anchor" }
          native_select(field_name(:anchor), @available_anchors, @payment_term.anchor)
          FormFieldError { @payment_term.errors[:anchor].first }
        end
      end
    end
  end

  private

  def field_name(attr)
    "#{@parent_param}[payment_terms_attributes][#{@index}][#{attr}]"
  end

  def native_select(name, options, selected)
    select(
      name:  name,
      class: "flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs"
    ) do
      options.each do |value|
        option_attrs = { value: value }
        option_attrs[:selected] = true if value.to_s == selected.to_s
        option(**option_attrs) { value.humanize }
      end
    end
  end
end
