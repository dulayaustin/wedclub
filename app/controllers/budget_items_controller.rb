class BudgetItemsController < ApplicationController
  include BudgetPlanRefreshable

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_budget_item, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def new
    render_sheet_panel(frame_id: Views::BudgetItems::Form.frame_id(BudgetItem.new), content: form_view(BudgetItem.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::BudgetItems::Form.frame_id(@budget_item), content: form_view(@budget_item))
  end

  def create
    @budget_item = current_event.budget_items.new(create_budget_item_params)

    if @budget_item.save
      respond_with_refresh(notice: "Budget line added.")
    else
      respond_with_form_error(@budget_item, alert: "Could not add budget line.")
    end
  end

  def update
    if @budget_item.update(update_budget_item_params)
      respond_with_refresh(notice: "Budget line updated.")
    else
      respond_with_form_error(@budget_item, alert: "Could not update budget line.")
    end
  end

  def destroy
    @budget_item.destroy
    respond_with_refresh(notice: "Budget line deleted.")
  end

  private

  def set_budget_item
    @budget_item = current_event.budget_items.find_by(id: params[:id])
    return if @budget_item

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to budget_plan_path(status: status_filter), alert: "Budget line not found." }
    end
  end

  def respond_with_form_error(budget_item, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::BudgetItems::Form.dom_id(budget_item), form_view(budget_item)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to budget_plan_path(status: status_filter), alert: alert }
    end
  end

  def sheet_frame_fallback_path = budget_plan_path(status: status_filter)

  def form_view(budget_item)
    Views::BudgetItems::Form.new(
      budget_item: budget_item,
      sheet_mode: true,
      form_id: Views::BudgetItems::Form.dom_id(budget_item),
      status_filter: status_filter
    )
  end

  def create_budget_item_params
    attributes = params.expect(budget_item: [ :subject, :allocated_cost, :notes ])
    kind, value = attributes.delete(:subject).to_s.split(":", 2)

    case kind
    when "venue_role"        then attributes[:venue_role] = value if BudgetItem.venue_roles.key?(value)
    when "supplier_category" then attributes[:supplier_category_id] = value
    end

    attributes
  end

  def update_budget_item_params
    params.expect(budget_item: [ :allocated_cost, :notes ])
  end
end
