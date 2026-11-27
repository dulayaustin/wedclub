# frozen_string_literal: true

class Views::BudgetPlans::Section < Views::Base
  AMOUNT_COL = "w-full md:w-32 md:shrink-0"

  def initialize(group:, currency:, status_filter:)
    @group         = group
    @currency      = currency
    @status_filter = status_filter
  end

  def view_template
    return unless @group.any?

    Card do
      CardHeader do
        CardTitle do
          div(class: "flex items-center gap-2") do
            plain @group.title
            Badge(variant: :outline) { @group.lines.size.to_s }
          end
        end
      end
      CardContent(class: "space-y-3") do
        render_column_headers
        div(class: "space-y-2") do
          @group.lines.each do |line|
            render Views::BudgetPlans::Line.new(line: line, currency: @currency, status_filter: @status_filter)
          end
        end
        render_totals
      end
    end
  end

  private

  def render_column_headers
    div(class: "hidden md:flex items-center gap-3 px-4 text-xs font-medium uppercase tracking-wide text-muted-foreground") do
      div(class: "min-w-0 flex-1") { @group.line_heading }
      div(class: AMOUNT_COL) { "Allocated" }
      div(class: AMOUNT_COL) { "Actual" }
      div(class: AMOUNT_COL) { "Variance" }
      div(class: "w-16 shrink-0") { span(class: "sr-only") { "Actions" } }
    end
  end

  def render_totals
    div(class: "mt-1 flex flex-col gap-2 rounded-lg bg-muted/60 px-4 py-3 md:flex-row md:items-center md:gap-3") do
      div(class: "min-w-0 flex-1 text-sm font-semibold") { "#{@group.title} total" }
      total_cell("Allocated", @group.allocated)
      total_cell("Actual", @group.actual)
      total_cell("Variance", @group.variance, value_class: variance_class)
      div(class: "hidden md:block md:w-16 md:shrink-0")
    end
  end

  def total_cell(label, value, value_class: nil)
    div(class: [ "flex items-baseline justify-between gap-2 md:block", AMOUNT_COL ]) do
      span(class: "md:hidden text-xs text-muted-foreground") { label }
      span(class: [ "text-base font-semibold tabular-nums", value_class ]) do
        format_currency(value, currency: @currency)
      end
    end
  end

  def variance_class
    @group.variance.negative? ? "text-destructive" : nil
  end
end
