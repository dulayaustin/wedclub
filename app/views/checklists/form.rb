# frozen_string_literal: true

class Views::Checklists::Form < Views::Base
  def self.dom_id(checklist) = checklist.persisted? ? "checklist-edit-form-#{checklist.id}" : "checklist-add-form"

  def self.frame_id(checklist) = "#{dom_id(checklist)}-frame"

  def initialize(checklist:, sheet_mode: false, form_id: nil)
    @checklist = checklist
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @checklist.persisted?

      FormField do
        FormFieldLabel(for: "checklist_name", required: true) { "Name" }
        Input(
          id: "checklist_name",
          type: :text,
          name: "checklist[name]",
          value: @checklist.name.to_s,
          placeholder: "e.g. Things to bring on the wedding day",
          required: true
        )
        FormFieldError { @checklist.errors[:name].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @checklist.persisted? ? checklist_path(@checklist) : checklists_path
  def submit_label = @checklist.persisted? ? "Update Checklist" : "Add Checklist"
end
