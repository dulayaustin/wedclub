# frozen_string_literal: true

class Views::Shared::ContactChannelFields < Views::Base
  CHANNEL_TYPES = ContactChannel.channel_types.keys.freeze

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

      div(class: "flex items-end gap-2") do
        div(class: "w-32 shrink-0") do
          FormField do
            FormFieldLabel { "Type" }
            native_select(field_name(:channel_type), CHANNEL_TYPES, @contact_channel.channel_type)
            FormFieldError { @contact_channel.errors[:channel_type].first }
          end
        end

        div(class: "flex-1") do
          FormField do
            FormFieldLabel { "Contact" }
            Input(
              type:        :text,
              name:        field_name(:value),
              value:       @contact_channel.value.to_s,
              placeholder: "e.g. @handle, +63 917 555 1234"
            )
            FormFieldError { @contact_channel.errors[:value].first }
          end
        end

        Button(
          type:    :button,
          variant: :ghost,
          size:    :sm,
          icon:    true,
          class:   "cursor-pointer text-destructive hover:text-destructive shrink-0",
          aria:    { label: "Remove channel" },
          data:    { action: "click->nested-form#remove" }
        ) do
          heroicon "trash", variant: :outline, options: { class: "size-4" }
        end
      end
    end
  end

  private

  def field_name(attr)
    "#{@name_prefix}[#{@index}][#{attr}]"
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
