# frozen_string_literal: true

class Views::ChecklistGroups::Form < Views::Base
  def self.dom_id(checklist:, checklist_group:)
    return "checklist-group-edit-form-#{checklist_group.id}" if checklist_group.persisted?

    "checklist-group-form-#{checklist.id}"
  end

  def self.frame_id(checklist:, checklist_group:) = "#{dom_id(checklist: checklist, checklist_group: checklist_group)}-frame"

  def initialize(checklist:, checklist_group:, sheet_mode: false, form_id: nil)
    @checklist = checklist
    @group = checklist_group
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @group.persisted?

      FormField do
        FormFieldLabel(for: "checklist_group_name", required: true) { "Name" }
        Input(
          id: "checklist_group_name",
          type: :text,
          name: "checklist_group[name]",
          value: @group.name.to_s,
          placeholder: "e.g. Documents",
          required: true
        )
        FormFieldError { @group.errors[:name].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @group.persisted? ? checklist_group_path(@group) : checklist_checklist_groups_path(@checklist)
  def submit_label = @group.persisted? ? "Update Group" : "Add Group"
end
