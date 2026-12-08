# frozen_string_literal: true

class Views::FinancialReports::Section < Views::Base
  AMOUNT_COL = "w-full md:w-32 md:shrink-0 md:text-right"

  def initialize(group:, currency:)
    @group    = group
    @currency = currency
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
        Accordion(multiple: true, class: "space-y-2") do
          @group.lines.each do |line|
            render Views::FinancialReports::Line.new(line: line, currency: @currency)
          end
        end
        render_totals
      end
    end
  end

  private

  def render_column_headers
    div(class: "hidden md:flex items-center gap-3 px-4 md:pr-8 text-xs font-medium uppercase tracking-wide text-muted-foreground") do
      div(class: "min-w-0 flex-1") { "Item" }
      div(class: AMOUNT_COL) { "Actual Cost" }
      div(class: AMOUNT_COL) { "Paid" }
      div(class: AMOUNT_COL) { "Unpaid" }
    end
  end

  def render_totals
    div(class: "mt-1 flex flex-col gap-2 rounded-lg bg-muted/60 px-4 py-3 md:pr-8 md:flex-row md:items-center md:gap-3") do
      div(class: "min-w-0 flex-1 text-sm font-semibold") { "#{@group.title} total" }
      total_cell("Actual Cost", @group.actual_cost)
      total_cell("Paid", @group.paid, value_class: paid_amount_class(@group.paid))
      total_cell("Unpaid", @group.unpaid, value_class: unpaid_amount_class(@group.unpaid))
    end
  end

  def total_cell(label, value, value_class: nil)
    div(class: [ "flex items-baseline justify-between gap-2 md:justify-end", AMOUNT_COL ]) do
      span(class: "md:hidden text-xs text-muted-foreground") { label }
      span(class: [ "text-base font-semibold tabular-nums", value_class ]) do
        format_currency(value, currency: @currency)
      end
    end
  end
end
