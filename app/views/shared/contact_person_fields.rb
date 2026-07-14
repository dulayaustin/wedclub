# frozen_string_literal: true

class Views::Shared::ContactPersonFields < Views::Base
  def initialize(contact_person:, index:, parent_param:)
    @contact_person = contact_person
    @index          = index
    @parent_param   = parent_param
  end

  def view_template
    row_attrs = {
      class: "rounded-md border p-3 space-y-2 bg-muted/30",
      data:  {
        nested_form_target:            "row",
        controller:                    "nested-form",
        nested_form_placeholder_value: "__CHANNEL_INDEX__"
      }
    }
    row_attrs[:data][:persisted] = "true" if @contact_person.persisted?

    div(**row_attrs) do
      input(type: :hidden, name: field_name(:id), value: @contact_person.id) if @contact_person.persisted?
      input(
        type:  :hidden,
        name:  field_name(:_destroy),
        value: "0",
        data:  { nested_form_target: "destroy" }
      )

      div(class: "flex items-end gap-2") do
        div(class: "flex-1") do
          FormField do
            FormFieldLabel { "Name" }
            Input(
              type:        :text,
              name:        field_name(:name),
              value:       @contact_person.name.to_s,
              placeholder: "e.g. Juan Dela Cruz"
            )
            FormFieldError { @contact_person.errors[:name].first }
          end
        end
        Button(
          type:    :button,
          variant: :ghost,
          size:    :sm,
          icon:    true,
          class:   "cursor-pointer text-destructive hover:text-destructive shrink-0",
          aria:    { label: "Remove contact person" },
          data:    { action: "click->nested-form#remove" }
        ) do
          heroicon "trash", variant: :outline, options: { class: "size-4" }
        end
      end

      FormField do
        FormFieldLabel { "Role" }
        Input(
          type:        :text,
          name:        field_name(:role),
          value:       @contact_person.role.to_s,
          placeholder: "e.g. Owner, Agent"
        )
        FormFieldError { @contact_person.errors[:role].first }
      end

      div(class: "flex items-center gap-2") do
        input(type: :hidden, name: field_name(:is_primary), value: "0")
        Checkbox(
          id:      primary_dom_id,
          name:    field_name(:is_primary),
          value:   "1",
          checked: @contact_person.is_primary?
        )
        FormFieldLabel(for: primary_dom_id) { "Primary contact" }
      end

      render_channels
    end
  end

  private

  def render_channels
    div(class: "space-y-2") do
      div(class: "flex items-center justify-between") do
        div(class: "flex items-center gap-2") do
          span(class: "text-sm font-medium") { "Channels" }
          if channels.any?
            span(class: "text-xs text-muted-foreground") { channels.size == 1 ? "1 channel" : "#{channels.size} channels" }
          end
        end
        Button(
          type:    :button,
          variant: :outline,
          size:    :sm,
          class:   "gap-1.5 cursor-pointer",
          data:    { action: "click->nested-form#add" }
        ) do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Add Channel"
        end
      end

      div(class: "space-y-2", data: { nested_form_target: "rows" }) do
        @contact_person.contact_channels.each_with_index do |channel, idx|
          render Views::Shared::ContactChannelFields.new(
            contact_channel: channel,
            index:           idx,
            name_prefix:     channels_name_prefix
          )
        end
      end

      template(data: { nested_form_target: "template" }) do
        render Views::Shared::ContactChannelFields.new(
          contact_channel: ContactChannel.new,
          index:           "__CHANNEL_INDEX__",
          name_prefix:     channels_name_prefix
        )
      end
    end
  end

  def channels
    @channels ||= @contact_person.contact_channels.reject(&:marked_for_destruction?)
  end

  def primary_dom_id
    "#{@parent_param}_contact_persons_#{@index}_is_primary"
  end

  def channels_name_prefix
    field_name(:contact_channels_attributes)
  end

  def field_name(attr)
    "#{@parent_param}[contact_persons_attributes][#{@index}][#{attr}]"
  end
end
