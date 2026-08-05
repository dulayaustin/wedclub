# frozen_string_literal: true

class Views::FinancialReports::Line < Views::Base
  AMOUNT_COL = Views::FinancialReports::Section::AMOUNT_COL

  def initialize(line:, currency:)
    @line     = line
    @currency = currency
  end

  def view_template
    AccordionItem(id: dom_id, class: "border rounded-lg") do
      AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
        div(class: "flex min-w-0 flex-1 flex-col gap-2 text-left md:flex-row md:items-center md:gap-3") do
          render_identity
          amount_cell("Actual Cost", @line.actual_cost)
          amount_cell("Paid", @line.paid, value_class: paid_class)
          amount_cell("Unpaid", @line.unpaid, value_class: unpaid_class)
        end
        AccordionIcon()
      end

      AccordionContent do
        div(class: "space-y-3 px-4 pb-4") do
          div(class: "flex items-center justify-between gap-3") do
            p(class: "text-sm font-medium") { "Payments" }
            Link(href: payable_path, variant: :link, size: :sm,
                 class: "h-auto gap-1 px-0 py-0 text-xs text-muted-foreground hover:text-foreground") do
              plain "View details"
              heroicon "arrow-up-right", variant: :outline, options: { class: "size-3.5" }
            end
          end
          render Views::FinancialReports::PaymentsTable.new(line: @line, currency: @currency)
        end
      end
    end
  end

  private

  def render_identity
    div(class: "flex min-w-0 flex-1 items-center gap-2") do
      div(class: "min-w-0") do
        p(class: "truncate text-sm font-medium") { @line.name }
        if @line.subtitle.present?
          p(class: "truncate text-xs text-muted-foreground") { @line.subtitle }
        end
      end
      Badge(variant: status_variant, class: "shrink-0") { @line.status.humanize }
    end
  end

  def amount_cell(label, value, value_class: nil)
    div(class: [ "flex items-center justify-between gap-2 md:block", AMOUNT_COL ]) do
      span(class: "md:hidden text-xs text-muted-foreground") { label }
      span(class: [ "text-sm tabular-nums", value_class ]) { format_currency(value, currency: @currency) }
    end
  end

  def paid_class
    @line.paid.positive? ? "text-green-600" : "text-muted-foreground"
  end

  def unpaid_class
    return "text-amber-600" if @line.overpaid?
    @line.unpaid.positive? ? "text-destructive" : "text-green-600"
  end

  def status_variant
    @line.status == "booked" ? :success : :sky
  end

  def payable_path
    case @line.payable
    when EventVenue    then event_venue_path(@line.payable)
    when EventSupplier then event_supplier_path(@line.payable)
    end
  end

  def dom_id
    "financial-report-line-#{@line.payable.model_name.param_key}-#{@line.payable.id}"
  end
end
