# frozen_string_literal: true

class Views::BudgetPlans::Show < Views::Base
  def initialize(plan:, event:, status_filter:)
    @plan          = plan
    @event         = event
    @status_filter = status_filter
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(
      title: "Budget",
      subtitle: "Plan spending by category and compare it against actual costs",
      actions: method(:render_actions)
    ) do
      render Views::BudgetPlans::Body.new(plan: @plan, event: @event, status_filter: @status_filter)
    end
  end

  private

  def render_actions
    render Views::BudgetPlans::Actions.new(event: @event, plan: @plan, status_filter: @status_filter)
  end
end
