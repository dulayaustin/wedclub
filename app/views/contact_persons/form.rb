# frozen_string_literal: true

class Views::ContactPersons::Form < Views::Base
  CHANNELS_NAME_PREFIX = "contact_person[contact_channels_attributes]"
  CHANNEL_PLACEHOLDER  = "__CHANNEL_INDEX__"

  def self.dom_id(scope:, contact_person:)
    contact_person.persisted? ? "#{scope}-person-#{contact_person.id}" : "#{scope}-new"
  end

  def initialize(contact_person:, contactable:, scope:)
    @contact_person = contact_person
    @contactable    = contactable
    @scope          = scope
    @form_id        = self.class.dom_id(scope: scope, contact_person: contact_person)
  end

  def view_template
    Form(
      action: form_url,
      method: :post,
      id:     @form_id,
      class:  "space-y-4",
      data:   {
        controller: "turbo-dialog",
        action:     "turbo:submit-end->turbo-dialog#closeOnSuccess"
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @contact_person.persisted?
      input(type: :hidden, name: "scope", value: @scope)

      FormField do
        FormFieldLabel(for: "#{@form_id}_name") { "Name" }
        Input(
          id:          "#{@form_id}_name",
          type:        :text,
          name:        field_name(:name),
          value:       @contact_person.name.to_s,
          placeholder: "e.g. Juan Dela Cruz"
        )
        FormFieldError { @contact_person.errors[:name].first }
      end

      FormField do
        FormFieldLabel(for: "#{@form_id}_role") { "Role" }
        Input(
          id:          "#{@form_id}_role",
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
          id:      "#{@form_id}_is_primary",
          name:    field_name(:is_primary),
          value:   "1",
          checked: @contact_person.is_primary?
        )
        FormFieldLabel(for: "#{@form_id}_is_primary") { "Primary contact" }
      end

      render_channels

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def render_channels
    div(
      class: "space-y-2",
      data:  {
        controller:                    "nested-form",
        nested_form_placeholder_value: CHANNEL_PLACEHOLDER
      }
    ) do
      div(class: "flex items-center justify-between") do
        span(class: "text-sm font-medium") { "Channels" }
        Button(
          type:    :button,
          variant: :outline,
          size:    :sm,
          class:   "gap-1.5",
          data:    { action: "click->nested-form#add" }
        ) do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Add Channel"
        end
      end

      div(class: "space-y-2", data: { nested_form_target: "rows" }) do
        channels.each_with_index do |channel, index|
          render Views::Shared::ContactChannelFields.new(
            contact_channel: channel,
            index:           index,
            name_prefix:     CHANNELS_NAME_PREFIX
          )
        end
      end

      template(data: { nested_form_target: "template" }) do
        render Views::Shared::ContactChannelFields.new(
          contact_channel: ContactChannel.new,
          index:           CHANNEL_PLACEHOLDER,
          name_prefix:     CHANNELS_NAME_PREFIX
        )
      end
    end
  end

  def channels
    @channels ||= begin
      existing = @contact_person.contact_channels.reject(&:marked_for_destruction?)
      existing.presence || [ @contact_person.contact_channels.build ]
    end
  end

  def form_url
    if @contact_person.persisted?
      contact_person_path(@contact_person)
    elsif @contactable.is_a?(EventSupplier)
      event_supplier_contact_persons_path(@contactable)
    else
      event_venue_contact_persons_path(@contactable)
    end
  end

  def field_name(attribute)
    "contact_person[#{attribute}]"
  end

  def submit_label = @contact_person.persisted? ? "Save Contact" : "Add Contact"
end
