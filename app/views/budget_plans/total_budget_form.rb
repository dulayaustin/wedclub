# frozen_string_literal: true

class Views::BudgetPlans::TotalBudgetForm < Views::Base
  def self.dom_id = "budget-plan-total-budget-form"

  def self.frame_id = "#{dom_id}-frame"

  def initialize(event:, sheet_mode: false, status_filter: nil)
    @event         = event
    @sheet_mode    = sheet_mode
    @status_filter = status_filter
  end

  def view_template
    form_attrs = { action: budget_plan_path, method: :post, class: "space-y-4", id: self.class.dom_id }
    if @sheet_mode
      form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" }
    end

    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "status", value: @status_filter)

      FormField do
        FormFieldLabel(for: "event_total_budget", class: "sr-only") { "Total Budget" }
        div(class: "flex items-center gap-2") do
          span(class: "text-sm text-muted-foreground") { currency_symbol_for(@event.currency) }
          Input(
            id:          "event_total_budget",
            type:        :number,
            name:        "event[total_budget]",
            value:       number_with_precision(@event.total_budget, precision: 2),
            placeholder: "0.00",
            step:        "0.01",
            min:         "0"
          )
        end
        FormFieldError { @event.errors[:total_budget].first }
      end

      Text(size: "1", weight: "muted") { "Leave blank to plan without a ceiling." }

      Button(type: :submit, variant: :primary, class: "w-full") { "Save Budget" }
    end
  end
end
