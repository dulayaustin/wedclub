# frozen_string_literal: true

class Views::SupplierCategories::Form < Views::Base
  def initialize(supplier_category:, sheet_mode: false, form_id: nil)
    @supplier_category = supplier_category
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @supplier_category.persisted?

      FormField do
        FormFieldLabel(for: "supplier_category_name") { "Name" }
        Input(
          id: "supplier_category_name",
          type: :text,
          name: "supplier_category[name]",
          value: @supplier_category.name.to_s,
          placeholder: "Enter category name",
          required: true
        )
        FormFieldError { @supplier_category.errors[:name].first }
      end

      FormField do
        FormFieldLabel { "Status" }
        Select do
          SelectInput(name: "supplier_category[status]", value: @supplier_category.status.to_s, id: "supplier_category_status")
          SelectTrigger do
            SelectValue(placeholder: "Select status", id: "supplier_category_status") { @supplier_category.status&.humanize }
          end
          SelectContent(outlet_id: "supplier_category_status") do
            SelectGroup do
              [ :active, :inactive ].each do |s|
                SelectItem(value: s.to_s) { s.to_s.humanize }
              end
            end
          end
        end
        FormFieldError { @supplier_category.errors[:status].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @supplier_category.persisted? ? supplier_category_path(@supplier_category) : supplier_categories_path
  def submit_label = @supplier_category.persisted? ? "Update Category" : "Add Category"
end
