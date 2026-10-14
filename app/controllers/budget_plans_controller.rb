class BudgetPlansController < ApplicationController
  include BudgetPlanRefreshable

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :require_turbo_frame, only: [ :edit ]

  def show
    render Views::BudgetPlans::Show.new(plan: budget_plan, event: current_event, status_filter: status_filter)
  end

  def edit
    render_sheet_panel(
      frame_id: Views::BudgetPlans::TotalBudgetForm.frame_id,
      content:  total_budget_form_view(current_event)
    )
  end

  def update
    if current_event.update(budget_plan_params)
      respond_with_refresh(notice: "Total budget updated.")
    else
      respond_with_form_error(current_event, alert: "Could not update total budget.")
    end
  end

  private

  def respond_with_form_error(event, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::BudgetPlans::TotalBudgetForm.dom_id, total_budget_form_view(event)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to budget_plan_path(status: status_filter), alert: alert }
    end
  end

  def sheet_frame_fallback_path = budget_plan_path(status: status_filter)

  def total_budget_form_view(event)
    Views::BudgetPlans::TotalBudgetForm.new(event: event, sheet_mode: true, status_filter: status_filter)
  end

  def budget_plan_params
    params.expect(event: [ :total_budget ])
  end
end
