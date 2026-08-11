# frozen_string_literal: true

class Views::BudgetPlans::Line < Views::Base
  AMOUNT_COL = Views::BudgetPlans::Section::AMOUNT_COL

  def initialize(line:, currency:, status_filter:)
    @line          = line
    @currency      = currency
    @status_filter = status_filter
  end

  def view_template
    div(class: "flex flex-col gap-2 rounded-lg border px-4 py-3 md:flex-row md:items-center md:gap-3") do
      render_identity
      amount_cell("Allocated", @line.allocated)
      amount_cell("Actual", @line.actual)
      amount_cell("Variance", @line.variance, value_class: variance_class)
      render_actions
    end
  end

  private

  def render_identity
    div(class: "flex min-w-0 flex-1 items-center gap-2") do
      div(class: "min-w-0") do
        p(class: "truncate text-sm font-medium") { @line.name }
        p(class: "truncate text-xs text-muted-foreground") { @line.subtitle }
      end
      unless @line.budgeted?
        Badge(variant: :amber, class: "shrink-0") { "Unbudgeted" }
      end
      if @line.over_budget?
        Badge(variant: :destructive, class: "shrink-0") { "Over" }
      end
    end
  end

  def amount_cell(label, value, value_class: nil)
    div(class: [ "flex items-center justify-between gap-2 md:block", AMOUNT_COL ]) do
      span(class: "md:hidden text-xs text-muted-foreground") { label }
      span(class: [ "text-sm tabular-nums", value_class ]) { format_currency(value, currency: @currency) }
    end
  end

  def variance_class
    @line.variance.negative? ? "text-destructive font-medium" : "text-muted-foreground"
  end

  def render_actions
    div(class: "flex shrink-0 items-center justify-end gap-1 md:w-16") do
      next unless @line.budgeted?

      render_edit_sheet
      render_delete_dialog
    end
  end

  def render_edit_sheet
    Sheet do
      SheetTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit budget line" }) do
              heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Edit" }
        end
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader { SheetTitle { "Edit Budget Line" } }
        SheetMiddle do
          render Views::BudgetItems::Form.new(
            budget_item: @line.budget_item,
            sheet_mode: true,
            form_id: Views::BudgetItems::Form.dom_id(@line.budget_item),
            status_filter: @status_filter
          )
        end
      end
    end
  end

  def render_delete_dialog
    AlertDialog do
      AlertDialogTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true,
                   class: "text-destructive hover:text-destructive",
                   aria: { label: "Delete budget line" }) do
              heroicon "trash", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Delete" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Delete budget line?" }
          AlertDialogDescription { delete_warning }
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(action: budget_item_path(@line.budget_item), method: :post,
               data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            input(type: :hidden, name: "status", value: @status_filter)
            Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
          end
        end
      end
    end
  end

  def delete_warning
    "This removes the budget allocation for \"#{@line.name}\". " \
      "Any actual spend stays recorded and will show as unbudgeted. This action cannot be undone."
  end
end
