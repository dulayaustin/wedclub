# frozen_string_literal: true

class Views::Shared::AddressSection < Views::Base
  OTHER = AddressOptions::OTHER

  # Shared styling for the native selects and manual-entry text inputs, matching
  # Views::Shared::ContactChannelFields#native_select.
  FIELD_CLASSES = "flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs"

  # Selects add a disabled treatment (greyed out, not-allowed cursor) that tracks
  # the native `disabled` attribute the JS toggles as the cascade enables fields.
  SELECT_CLASSES = "#{FIELD_CLASSES} disabled:cursor-not-allowed disabled:opacity-50 disabled:bg-muted"

  # New addresses default to the Philippines (the structured country), so the
  # Province dropdown is immediately usable.
  DEFAULT_COUNTRY = AddressOptions::PH_NAME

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

              cascade_fields(address)
            end
          end
        end
      end
    end
  end

  private

  # The Country -> Province -> City cascade. The Philippines uses structured PSGC
  # dropdowns; other countries fall back to free-text Province/City. The JS
  # controller (address_cascade_controller.js) drives subsequent changes; here we
  # render the correct initial mode (dropdown / free-text / disabled), pre-selected
  # options, and manual-entry text for saved values absent from the dataset.
  def cascade_fields(address)
    country_name = address.country.presence || DEFAULT_COUNTRY
    state_name   = address.state.to_s
    city_name    = address.city.to_s

    ph            = AddressOptions.structured_country?(country_name)
    country_known = AddressOptions.known_country?(country_name)
    country_manual = country_name.present? && !country_known

    state_known  = AddressOptions.known_state?(country_name, state_name)
    state_mode   = field_mode(ph: ph, country_present: country_name.present?, parent_ready: ph)
    state_manual = state_mode == :dropdown && state_name.present? && !state_known

    city_known = AddressOptions.known_city?(country_name, state_name, city_name)
    city_mode  = city_field_mode(ph:, country_present: country_name.present?, state_known:, state_manual:, state_present: state_name.present?)
    city_manual = city_mode == :dropdown && city_name.present? && !city_known

    province_code = AddressOptions.province_code_for(state_name)

    div(
      class: "grid grid-cols-1 md:grid-cols-3 gap-4",
      data:  { controller: "address-cascade", "address-cascade-url-value": address_options_path }
    ) do
      cascade_field(
        field:           "country",
        label:           "Country",
        placeholder:     "Select country",
        options:         AddressOptions.countries,
        selected:        select_value(country_manual, country_known, country_name),
        select_visible:  true,
        select_disabled: false,
        text_visible:    country_manual,
        text_value:      (country_manual ? country_name : ""),
        value:           country_name,
        error:           address.errors[:country].first
      )

      cascade_field(
        field:           "state",
        label:           "Province",
        placeholder:     "Select province",
        options:         (ph ? AddressOptions.states(AddressOptions::PH_CODE) : []),
        selected:        (state_mode == :dropdown ? select_value(state_manual, state_known, state_name) : ""),
        select_visible:  state_mode != :text,
        select_disabled: state_mode == :disabled,
        text_visible:    state_mode == :text || state_manual,
        text_value:      ((state_mode == :text || state_manual) ? state_name : ""),
        value:           state_name,
        error:           address.errors[:state].first
      )

      cascade_field(
        field:           "city",
        label:           "City",
        placeholder:     "Select city / municipality",
        options:         ((ph && state_known) ? AddressOptions.cities(AddressOptions::PH_CODE, province_code) : []),
        selected:        (city_mode == :dropdown ? select_value(city_manual, city_known, city_name) : ""),
        select_visible:  city_mode != :text,
        select_disabled: city_mode == :disabled,
        text_visible:    city_mode == :text || city_manual,
        text_value:      ((city_mode == :text || city_manual) ? city_name : ""),
        value:           city_name,
        error:           address.errors[:city].first
      )
    end
  end

  # Province field mode: dropdown when the country is structured (PH), free-text
  # when some other country is chosen, disabled until a country is chosen.
  def field_mode(ph:, country_present:, parent_ready:)
    return :dropdown if ph && parent_ready
    return :text if country_present

    :disabled
  end

  # City field mode mirrors the province: dropdown once a PH province is chosen,
  # free-text abroad or when the province is entered manually, disabled otherwise.
  def city_field_mode(ph:, country_present:, state_known:, state_manual:, state_present:)
    return :dropdown if ph && state_known
    return :text if ph && (state_manual || state_present)
    return :disabled if ph
    return :text if country_present

    :disabled
  end

  def cascade_field(field:, label:, placeholder:, options:, selected:, select_visible:, select_disabled:, text_visible:, text_value:, value:, error:)
    field_id = "#{@parent_param}_address_#{field}"

    FormField do
      FormFieldLabel(for: field_id) { label }

      cascade_select(
        field:, field_id:, options:, selected:, placeholder:,
        visible: select_visible, disabled: select_disabled
      )

      input(
        type:  :hidden,
        name:  "#{@parent_param}[address_attributes][#{field}]",
        value: value.to_s,
        data:  { address_cascade_target: "#{field}Value" }
      )

      input(
        type:        :text,
        class:       "#{FIELD_CLASSES}",
        placeholder: "Enter #{label.downcase}",
        value:       text_value.to_s,
        hidden:      !text_visible,
        data:        {
          address_cascade_target: "#{field}Text",
          action:                 "input->address-cascade##{field}Typed"
        }
      )

      FormFieldError { error }
    end
  end

  def cascade_select(field:, field_id:, options:, selected:, placeholder:, visible:, disabled:)
    select(
      id:       field_id,
      class:    SELECT_CLASSES,
      hidden:   !visible,
      disabled: disabled,
      data:     {
        address_cascade_target: "#{field}Select",
        action:                 "change->address-cascade##{field}Changed"
      }
    ) do
      option(value: "", selected: selected.blank?) { placeholder }

      options.each do |name, code|
        option_attrs = { value: name, selected: matches?(selected, name) }
        option_attrs[:data] = { code: code } if code
        option(**option_attrs) { name }
      end

      option(value: OTHER, selected: selected == OTHER) { "Other (not listed)" }
    end
  end

  # The <select>'s selected option value: OTHER when the saved value needs manual
  # entry, the place name when it's in the dataset, or "" otherwise.
  def select_value(manual, known, name)
    return OTHER if manual
    return name if known

    ""
  end

  def matches?(selected, name)
    selected.present? && selected != OTHER && selected.casecmp?(name)
  end

  def expanded?(address)
    address.present? && !address.blank?
  end
end
