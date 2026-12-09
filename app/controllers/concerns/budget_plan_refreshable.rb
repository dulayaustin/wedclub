module BudgetPlanRefreshable
  extend ActiveSupport::Concern

  private

  def status_filter
    @status_filter ||= if Events::PayableStatusFilter::STATUS_FILTERS.include?(params[:status])
      params[:status]
    else
      Events::PayableStatusFilter::DEFAULT_STATUS
    end
  end

  def budget_plan
    @budget_plan ||= Events::BudgetPlan.new(event: current_event, status: status_filter).call
  end

  def respond_with_refresh(notice:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::BudgetPlans::Body.dom_id, budget_plan_body_view, method: :morph),
          replace_view(Views::BudgetPlans::Actions.dom_id, budget_plan_actions_view, method: :morph),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to budget_plan_path(status: status_filter), notice: notice }
    end
  end

  def budget_plan_body_view
    Views::BudgetPlans::Body.new(plan: budget_plan, event: current_event, status_filter: status_filter)
  end

  def budget_plan_actions_view
    Views::BudgetPlans::Actions.new(event: current_event, plan: budget_plan, status_filter: status_filter)
  end
end
