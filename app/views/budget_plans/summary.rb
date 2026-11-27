# frozen_string_literal: true

class Views::BudgetPlans::Summary < Views::Base
  REMAINING_EXPLANATION = "Total Budget - Actual Spend"

  def initialize(plan:)
    @plan = plan
  end

  def view_template
    div(class: "grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4") do
      stat_card("Total Budget", @plan.total_budget, empty_label: "Not set")
      stat_card("Allocated", @plan.allocated, value_class: allocated_class, hint: allocated_hint)
      stat_card("Actual Spend", @plan.actual)
      stat_card("Remaining", @plan.remaining, value_class: remaining_class, info: REMAINING_EXPLANATION)
    end
  end

  private

  def stat_card(label, value, value_class: nil, hint: nil, empty_label: nil, info: nil)
    Card(class: "p-4 space-y-1") do
      div(class: "flex items-center gap-1") do
        p(class: "text-sm text-muted-foreground") { label }
        info_tooltip(label, info) if info
      end
      p(class: [ "text-2xl font-semibold break-words", value_class ]) do
        value.nil? ? (empty_label || "—") : format_currency(value, currency: @plan.currency)
      end
      p(class: "text-xs text-muted-foreground") { hint } if hint
    end
  end

  def info_tooltip(label, explanation)
    Tooltip do
      TooltipTrigger do
        button(type: :button, class: "flex cursor-help text-muted-foreground hover:text-foreground",
               aria: { label: "How #{label.downcase} is calculated: #{explanation}" }) do
          heroicon "information-circle", variant: :outline, options: { class: "size-4" }
        end
      end
      TooltipContent(class: "max-w-xs whitespace-normal text-xs") { explanation }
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
