# frozen_string_literal: true

class Views::BudgetPlans::Summary < Views::Base
  def initialize(plan:)
    @plan = plan
  end

  def view_template
    div(class: "grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4") do
      stat_card("Total Budget", @plan.total_budget, empty_label: "Not set")
      stat_card("Allocated", @plan.allocated, value_class: allocated_class, hint: allocated_hint)
      stat_card("Actual Spend", @plan.actual)
      stat_card("Remaining", @plan.remaining, value_class: remaining_class)
    end
  end

  private

  def stat_card(label, value, value_class: nil, hint: nil, empty_label: nil)
    Card(class: "p-4 space-y-1") do
      p(class: "text-sm text-muted-foreground") { label }
      p(class: [ "text-2xl font-semibold break-words", value_class ]) do
        value.nil? ? (empty_label || "—") : format_currency(value, currency: @plan.currency)
      end
      p(class: "text-xs text-muted-foreground") { hint } if hint
    end
  end

  def allocated_class
    @plan.over_allocated? ? "text-destructive" : nil
  end

  def allocated_hint
    return unless @plan.total_budget

    if @plan.over_allocated?
      "#{format_currency(@plan.unallocated.abs, currency: @plan.currency)} over the total budget"
    else
      "#{format_currency(@plan.unallocated, currency: @plan.currency)} left to allocate"
    end
  end

  def remaining_class
    @plan.over_budget? ? "text-destructive" : nil
  end
end
