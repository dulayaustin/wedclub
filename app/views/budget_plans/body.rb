# frozen_string_literal: true

class Views::BudgetPlans::Body < Views::Base
  def self.dom_id = "budget-plan-body"

  def initialize(plan:, event:, status_filter:)
    @plan          = plan
    @event         = event
    @status_filter = status_filter
  end

  def view_template
    div(id: self.class.dom_id, class: "space-y-6") do
      render Views::BudgetPlans::Summary.new(plan: @plan)

      if @plan.any?
        @plan.groups.each do |group|
          render Views::BudgetPlans::Section.new(group: group, currency: @plan.currency, status_filter: @status_filter)
        end
      else
        render_empty_state
      end
    end
  end

  private

  def render_empty_state
    Card do
      CardContent(class: "py-10 text-center space-y-3") do
        heroicon "calculator", variant: :outline, options: { class: "size-8 mx-auto text-muted-foreground" }
        Text(size: "2", weight: "muted") { empty_message }
        div(class: "flex items-center justify-center gap-2") do
          if filtered_out_records?
            Link(href: budget_plan_path(status: Events::PayableStatusFilter::ALL_STATUSES),
                 variant: :outline, size: :sm) { "Show all" }
          else
            Link(href: event_venues_path, variant: :outline, size: :sm) { "Add a venue" }
            Link(href: event_suppliers_path, variant: :outline, size: :sm) { "Add a supplier" }
          end
        end
        Text(size: "1", weight: "muted", class: "mx-auto max-w-md") do
          plain "Budgeting is optional. Skip it and the "
          a(href: financial_report_path,
            class: "underline underline-offset-2 hover:text-foreground") { "Financial Report" }
          plain " still tracks everything you book and pay."
        end
      end
    end
  end

  def empty_message
    if filtered_out_records?
      "No budget lines or #{@status_filter} spend to show. Switch the filter to see everything."
    else
      "No budget lines yet. Allocate your total budget across venue roles and supplier categories."
    end
  end

  def filtered_out_records?
    @plan.status_counts.fetch(Events::PayableStatusFilter::ALL_STATUSES, 0).positive?
  end
end
