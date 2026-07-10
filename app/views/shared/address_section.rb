# frozen_string_literal: true

class Views::Shared::AddressSection < Views::Base
  def initialize(addressable:, parent_param:)
    @addressable  = addressable
    @parent_param = parent_param
  end

  def view_template
    address = @addressable.address || @addressable.build_address

    div(class: "space-y-2") do
      Accordion do
        AccordionItem(open: expanded?(address), class: "border rounded-lg") do
          AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
            div(class: "flex items-center gap-3") do
              span(class: "text-sm font-medium") { "Address Details" }
              summary = address.city_state_country
              if summary.present?
                span(class: "text-xs text-muted-foreground") { summary }
              end
            end
            AccordionIcon()
          end

          AccordionContent do
            div(class: "space-y-4 px-4 pb-4") do
              input(type: :hidden, name: "#{@parent_param}[address_attributes][id]", value: address.id) if address.persisted?

              FormField do
                FormFieldLabel(for: "#{@parent_param}_address_line1") { "Address Line 1" }
                Input(id: "#{@parent_param}_address_line1", type: :text, name: "#{@parent_param}[address_attributes][line1]", value: address.line1.to_s, placeholder: "Street address", autocomplete: "organization")
                FormFieldError { address.errors[:line1].first }
              end

              FormField do
                FormFieldLabel(for: "#{@parent_param}_address_line2") { "Address Line 2" }
                Input(id: "#{@parent_param}_address_line2", type: :text, name: "#{@parent_param}[address_attributes][line2]", value: address.line2.to_s, placeholder: "Apt, suite, unit, etc.", autocomplete: "organization")
                FormFieldError { address.errors[:line2].first }
              end

              div(class: "grid grid-cols-3 gap-4") do
                FormField do
                  FormFieldLabel(for: "#{@parent_param}_address_city") { "City" }
                  Input(id: "#{@parent_param}_address_city", type: :text, name: "#{@parent_param}[address_attributes][city]", value: address.city.to_s, placeholder: "City", autocomplete: "organization")
                  FormFieldError { address.errors[:city].first }
                end

                FormField do
                  FormFieldLabel(for: "#{@parent_param}_address_state") { "State / Province" }
                  Input(id: "#{@parent_param}_address_state", type: :text, name: "#{@parent_param}[address_attributes][state]", value: address.state.to_s, placeholder: "State", autocomplete: "organization")
                  FormFieldError { address.errors[:state].first }
                end

                FormField do
                  FormFieldLabel(for: "#{@parent_param}_address_country") { "Country" }
                  Input(id: "#{@parent_param}_address_country", type: :text, name: "#{@parent_param}[address_attributes][country]", value: address.country.to_s, placeholder: "Country", autocomplete: "organization")
                  FormFieldError { address.errors[:country].first }
                end
              end
            end
          end
        end
      end
    end
  end

  private

  def expanded?(address)
    address.present? && !address.blank?
  end
end
