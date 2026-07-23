# frozen_string_literal: true

# Phone input split into a country dial-code selector (default PH +63) and a
# national number field. A Stimulus controller (phone-field) concatenates the two
# into a hidden field submitted as "#{parent_param}[#{attribute}]", so storage
# stays a single string column (e.g. "+63 917 123 4567").
class Views::Shared::PhoneField < Views::Base
  FIELD_CLASSES  = "flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs"
  SELECT_CLASSES = "flex h-9 w-16 shrink-0 rounded-md border border-input bg-transparent px-2 py-1 text-sm shadow-xs"

  def initialize(record:, parent_param:, attribute: :phone, label: "Phone")
    @record       = record
    @parent_param = parent_param
    @attribute    = attribute
    @label        = label
  end

  def view_template
    dial, number = PhoneOptions.split(@record.public_send(@attribute))
    field_id     = "#{@parent_param}_#{@attribute}"

    FormField do
      FormFieldLabel(for: field_id) { @label }

      div(class: "flex gap-2", data: { controller: "phone-field" }) do
        select(
          class: SELECT_CLASSES,
          aria_label: "Country code",
          data: {
            phone_field_target: "dialCode",
            action: "change->phone-field#combine focus->phone-field#expand blur->phone-field#collapse"
          }
        ) do
          PhoneOptions.dial_codes.each do |label, code|
            option(value: code, selected: code == dial, data: { label: label }) { code }
          end
        end

        input(
          id: field_id,
          type: :tel,
          class: FIELD_CLASSES,
          value: number,
          autocomplete: "tel-national",
          placeholder: "917 123 4567",
          data: {
            phone_field_target: "number",
            action: "input->phone-field#combine"
          }
        )

        input(
          type: :hidden,
          name: "#{@parent_param}[#{@attribute}]",
          value: @record.public_send(@attribute).to_s,
          data: { phone_field_target: "combined" }
        )
      end

      FormFieldError { @record.errors[@attribute].first }
    end
  end
end
