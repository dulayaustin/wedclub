# frozen_string_literal: true

class Views::BudgetItems::Form < Views::Base
  SUBJECT_ERROR_KEYS = [ :supplier_category, :supplier_category_id, :venue_role ].freeze

  def self.dom_id(budget_item)
    budget_item.persisted? ? "budget-item-edit-form-#{budget_item.id}" : "budget-item-add-form"
  end

  def self.frame_id(budget_item) = "#{dom_id(budget_item)}-frame"

  def initialize(budget_item:, sheet_mode: false, form_id: nil, status_filter: nil)
    @budget_item   = budget_item
    @sheet_mode    = sheet_mode
    @form_id       = form_id
    @status_filter = status_filter
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    if @sheet_mode
      form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" }
    end

    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @budget_item.persisted?
      input(type: :hidden, name: "status", value: @status_filter)

      render_base_error
      render_subject_field
      render_allocated_cost_field
      render_notes_field

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def render_base_error
    return if @budget_item.errors[:base].empty?

    Text(size: "2", class: "text-destructive") { @budget_item.errors[:base].first }
  end

  def render_subject_field
    FormField do
      FormFieldLabel(for: "budget_item_subject", required: true) { "Budget for" }

      if @budget_item.persisted?
        p(class: "text-sm font-medium") { @budget_item.name }
      else
        Select do
          SelectInput(name: "budget_item[subject]", value: "", id: "budget_item_subject")
          SelectTrigger do
            SelectValue(placeholder: "Select a venue role or supplier category", id: "budget_item_subject")
          end
          SelectContent(outlet_id: "budget_item_subject") do
            render_venue_role_options
            render_supplier_category_options
          end
        end
      end

      FormFieldError { subject_error }
    end
  end

  def subject_error
    SUBJECT_ERROR_KEYS.filter_map { |key| @budget_item.errors[key].first }.first
  end

  def render_venue_role_options
    return if available_venue_roles.empty?

    SelectGroup do
      SelectLabel { "Venue Roles" }
      available_venue_roles.each do |venue_role|
        SelectItem(value: "venue_role:#{venue_role}") { "#{venue_role.humanize} venue" }
      end
    end
  end

  def render_supplier_category_options
    return if available_supplier_categories.empty?

    SelectGroup do
      SelectLabel { "Supplier Categories" }
      available_supplier_categories.each do |supplier_category|
        SelectItem(value: "supplier_category:#{supplier_category.id}") { supplier_category.name }
      end
    end
  end

  def render_allocated_cost_field
    FormField do
      FormFieldLabel(for: "budget_item_allocated_cost", required: true) { "Allocated Cost" }
      div(class: "flex items-center gap-2") do
        span(class: "text-sm text-muted-foreground") { currency_symbol_for(currency) }
        Input(
          id:          "budget_item_allocated_cost",
          type:        :number,
          name:        "budget_item[allocated_cost]",
          value:       number_with_precision(@budget_item.allocated_cost, precision: 2),
          placeholder: "0.00",
          step:        "0.01",
          min:         "0",
          required:    true
        )
      end
      FormFieldError { @budget_item.errors[:allocated_cost].first }
    end
  end

  def render_notes_field
    FormField do
      FormFieldLabel(for: "budget_item_notes") { "Notes" }
      Textarea(id: "budget_item_notes", name: "budget_item[notes]", rows: "3") { @budget_item.notes.to_s }
      FormFieldError { @budget_item.errors[:notes].first }
    end
  end

  def available_venue_roles
    @available_venue_roles ||= BudgetItem.venue_roles.keys - current_event.budget_items.for_venues.map(&:venue_role)
  end

  def available_supplier_categories
    @available_supplier_categories ||= current_event.supplier_categories.where.missing(:budget_item).order(:name)
  end

  def currency
    @budget_item.currency || current_event.currency
  end

  def form_url
    @budget_item.persisted? ? budget_item_path(@budget_item) : budget_items_path
  end

  def submit_label
    @budget_item.persisted? ? "Update Budget Line" : "Add Budget Line"
  end
end
