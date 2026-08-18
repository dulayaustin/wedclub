# frozen_string_literal: true

class Views::GuestCategories::Form < Views::Base
  def self.dom_id(guest_category)
    guest_category.persisted? ? "guest-category-edit-form-#{guest_category.id}" : "guest-category-add-form"
  end

  def self.frame_id(guest_category) = "#{dom_id(guest_category)}-frame"

  def initialize(guest_category:, sheet_mode: false, form_id: nil)
    @guest_category = guest_category
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @guest_category.persisted?

      FormField do
        FormFieldLabel(for: "guest_category_name", required: true) { "Name" }
        Input(
          id: "guest_category_name",
          type: :text,
          name: "guest_category[name]",
          value: @guest_category.name.to_s,
          placeholder: "Enter category name",
          required: true
        )
        FormFieldError { @guest_category.errors[:name].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @guest_category.persisted? ? guest_category_path(@guest_category) : guest_categories_path
  def submit_label = @guest_category.persisted? ? "Update Category" : "Add Category"
end
