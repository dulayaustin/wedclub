# frozen_string_literal: true

class Views::BudgetPlans::Actions < Views::Base
  def self.dom_id = "budget-plan-actions"

  def initialize(event:, plan:, status_filter:)
    @event         = event
    @plan          = plan
    @status_filter = status_filter
  end

  def view_template
    div(id: self.class.dom_id, class: "flex items-center gap-2") do
      render_status_filter
      render_desktop_actions
      render_mobile_actions
    end
  end

  private

  def render_status_filter
    DropdownMenu do
      DropdownMenuTrigger do
        Button(variant: :outline, class: "gap-1.5") do
          heroicon "funnel", variant: :outline, options: { class: "size-4" }
          span(class: "hidden sm:inline") { active_label }
          Badge(variant: :outline, size: :sm) { count_for(@status_filter).to_s }
          heroicon "chevron-down", variant: :outline, options: { class: "size-4 opacity-50" }
        end
      end
      DropdownMenuContent do
        filter_options.each do |value, label|
          DropdownMenuItem(href: budget_plan_path(status: value),
                           class: value == @status_filter ? "bg-accent" : nil) do
            span { label }
            span(class: "ml-auto text-xs tabular-nums text-muted-foreground") { count_for(value).to_s }
          end
        end
      end
    end
  end

  def render_desktop_actions
    div(class: "hidden sm:flex items-center gap-2") do
      total_budget_sheet do
        SheetTrigger do
          Button(variant: :outline) { total_budget_label }
        end
      end

      add_budget_item_sheet do
        SheetTrigger do
          Button(variant: :primary) { "Add Budget Line" }
        end
      end
    end
  end

  def render_mobile_actions
    div(class: "sm:hidden") do
      DropdownMenu do
        DropdownMenuTrigger do
          Button(variant: :ghost, icon: true, aria: { label: "Budget actions" }) do
            heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
          end
        end
        DropdownMenuContent do
          total_budget_sheet do
            menu_sheet_trigger("banknotes") { total_budget_label }
          end

          add_budget_item_sheet do
            menu_sheet_trigger("plus") { "Add Budget Line" }
          end
        end
      end
    end
  end

  def total_budget_sheet(&trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader { SheetTitle { "Total Budget" } }
        SheetMiddle do
          render Views::BudgetPlans::TotalBudgetForm.new(
            event: @event, sheet_mode: true, status_filter: @status_filter
          )
        end
      end
    end
  end

  def add_budget_item_sheet(&trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader { SheetTitle { "Add Budget Line" } }
        SheetMiddle do
          render Views::BudgetItems::Form.new(
            budget_item: BudgetItem.new,
            sheet_mode: true,
            form_id: Views::BudgetItems::Form.dom_id(BudgetItem.new),
            status_filter: @status_filter
          )
        end
      end
    end
  end

  def menu_sheet_trigger(icon, &label)
    SheetTrigger(
      class: "block w-full",
      data:  { action: "click->ruby-ui--sheet#open click->ruby-ui--dropdown-menu#close" }
    ) do
      button(
        type: "button",
        role: "menuitem",
        class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 " \
               "text-sm hover:bg-accent hover:text-accent-foreground"
      ) do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        plain label.call
      end
    end
  end

  def filter_options
    [ [ Events::PayableStatusFilter::ALL_STATUSES, "All" ],
      *Events::PayableStatusFilter::STATUSES.map { |status| [ status, status.humanize ] } ]
  end

  def active_label = filter_options.to_h.fetch(@status_filter, "All")

  def count_for(value) = @plan.status_counts.fetch(value, 0)

  def total_budget_label
    @event.total_budget.present? ? "Edit Budget" : "Set Budget"
  end
end
