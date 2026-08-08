# frozen_string_literal: true

class Views::Shared::ContactChannelFields < Views::Base
  CHANNEL_TYPES = ContactChannel.channel_types.keys.freeze

  FIELD_CLASSES = "flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs"
  DIAL_CLASSES  = "flex h-9 w-16 shrink-0 rounded-md border border-input bg-transparent px-2 py-1 text-sm shadow-xs"

  def initialize(contact_channel:, index:, name_prefix:)
    @contact_channel = contact_channel
    @index           = index
    @name_prefix     = name_prefix
  end

  def view_template
    row_attrs = {
      class: "rounded-md border p-2 bg-background",
      data:  { nested_form_target: "row" }
    }
    row_attrs[:data][:persisted] = "true" if @contact_channel.persisted?

    div(**row_attrs) do
      input(type: :hidden, name: field_name(:id), value: @contact_channel.id) if @contact_channel.persisted?
      input(
        type:  :hidden,
        name:  field_name(:_destroy),
        value: "0",
        data:  { nested_form_target: "destroy" }
      )

      div(
        class: "flex flex-col gap-2 sm:flex-row sm:items-end",
        data:  {
          controller:                       "contact-channel",
          contact_channel_phone_types_value: ContactChannel::PHONE_CHANNELS.to_json
        }
      ) do
        # On mobile the type select shares its line with the remove button so the
        # contact value gets the full width below. At sm+ this wrapper collapses
        # (display: contents) and both rejoin the row directly.
        div(class: "flex items-end gap-2 sm:contents") do
          div(class: "flex-1 sm:w-32 sm:flex-none") do
            FormField do
              FormFieldLabel { "Type" }
              type_select
              FormFieldError { @contact_channel.errors[:channel_type].first }
            end
          end

          Button(
            type:    :button,
            variant: :ghost,
            size:    :sm,
            icon:    true,
            class:   "text-destructive hover:text-destructive shrink-0 sm:order-1",
            aria:    { label: "Remove channel" },
            data:    { action: "click->nested-form#remove" }
          ) do
            heroicon "trash", variant: :outline, options: { class: "size-4" }
          end
        end

        div(class: "sm:flex-1") do
          FormField do
            FormFieldLabel { "Contact" }
            value_fields
            FormFieldError { @contact_channel.errors[:value].first }
          end
        end
      end
    end
  end

  private

  def value_fields
    phone      = phone_channel?
    dial, number = PhoneOptions.split(@contact_channel.value)

    input(
      type:  :hidden,
      name:  field_name(:value),
      value: @contact_channel.value.to_s,
      data:  { contact_channel_target: "value" }
    )

    div(class: "flex gap-2", data: { contact_channel_target: "phoneFields" }, hidden: !phone) do
      dial_select(dial)
      input(
        type:         :tel,
        class:        FIELD_CLASSES,
        value:        (phone ? number : ""),
        autocomplete: "tel-national",
        placeholder:  "917 123 4567",
        data:         {
          contact_channel_target: "number",
          action:                 "input->contact-channel#sync"
        }
      )
    end

    input(
      type:        :text,
      class:       FIELD_CLASSES,
      value:       (phone ? "" : @contact_channel.value.to_s),
      placeholder: "e.g. @handle, email, URL",
      hidden:      phone,
      data:        {
        contact_channel_target: "text",
        action:                 "input->contact-channel#sync"
      }
    )
  end

  def phone_channel?
    current_type = @contact_channel.channel_type.presence || CHANNEL_TYPES.first
    ContactChannel::PHONE_CHANNELS.include?(current_type)
  end

  def dial_select(selected)
    select(
      class:      DIAL_CLASSES,
      aria_label: "Country code",
      data:       {
        contact_channel_target: "dialCode",
        action:                 "change->contact-channel#sync focus->contact-channel#expand blur->contact-channel#collapse"
      }
    ) do
      PhoneOptions.dial_codes.each do |label, code|
        option(value: code, selected: code == selected, data: { label: label }) { code }
      end
    end
  end

  def type_select
    select(
      name:  field_name(:channel_type),
      class: FIELD_CLASSES,
      data:  {
        contact_channel_target: "typeSelect",
        action:                 "change->contact-channel#typeChanged"
      }
    ) do
      CHANNEL_TYPES.each do |value|
        option_attrs = { value: value }
        option_attrs[:selected] = true if value.to_s == @contact_channel.channel_type.to_s
        option(**option_attrs) { value.humanize }
      end
    end
  end

  def field_name(attr)
    "#{@name_prefix}[#{@index}][#{attr}]"
  end
end
