# frozen_string_literal: true

class Views::EntourageTags::Form < Views::Base
  def self.dom_id(entourage_tag)
    entourage_tag.persisted? ? "entourage-tag-edit-form-#{entourage_tag.id}" : "entourage-tag-add-form"
  end

  def self.frame_id(entourage_tag) = "#{dom_id(entourage_tag)}-frame"

  def initialize(entourage_tag:, sheet_mode: false, form_id: nil)
    @entourage_tag = entourage_tag
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @entourage_tag.persisted?

      FormField do
        FormFieldLabel(for: "entourage_tag_name", required: true) { "Name" }
        Input(
          id: "entourage_tag_name",
          type: :text,
          name: "entourage_tag[name]",
          value: @entourage_tag.name.to_s,
          placeholder: "Enter tag name",
          required: true
        )
        FormFieldError { @entourage_tag.errors[:name].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @entourage_tag.persisted? ? entourage_tag_path(@entourage_tag) : entourage_tags_path
  def submit_label = @entourage_tag.persisted? ? "Update Tag" : "Add Tag"
end
