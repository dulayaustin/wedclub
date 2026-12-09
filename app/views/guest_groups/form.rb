# frozen_string_literal: true

class Views::GuestGroups::Form < Views::Base
  def self.dom_id(guest_group)
    guest_group.persisted? ? "guest-group-edit-form-#{guest_group.id}" : "guest-group-add-form"
  end

  def self.frame_id(guest_group) = "#{dom_id(guest_group)}-frame"

  def initialize(guest_group:, sheet_mode: false, form_id: nil)
    @guest_group = guest_group
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @guest_group.persisted?

      FormField do
        FormFieldLabel(for: "guest_group_name", required: true) { "Name" }
        Input(
          id: "guest_group_name",
          type: :text,
          name: "guest_group[name]",
          value: @guest_group.name.to_s,
          placeholder: "e.g. Santos Family",
          required: true
        )
        FormFieldError { @guest_group.errors[:name].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @guest_group.persisted? ? guest_group_path(@guest_group) : guest_groups_path
  def submit_label = @guest_group.persisted? ? "Update Group" : "Add Group"
end
