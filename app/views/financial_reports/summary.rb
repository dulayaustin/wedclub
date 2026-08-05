# frozen_string_literal: true

class Views::FinancialReports::Summary < Views::Base
  def initialize(report:)
    @report = report
  end

  def view_template
    div(class: "space-y-4") do
      div(class: "grid grid-cols-1 sm:grid-cols-3 gap-4") do
        stat_card("Total Cost", @report.actual_cost)
        stat_card("Paid", @report.paid, value_class: paid_class)
        stat_card(unpaid_label, @report.unpaid.abs, value_class: unpaid_class)
      end

      Card(class: "p-4 space-y-2") do
        div(class: "flex items-center justify-between gap-3") do
          div(class: "flex items-center gap-2") do
            Text(size: "2", weight: "muted") { "Payment progress" }
            Badge(variant: status_badge_variant, size: :sm) { status.to_s.humanize }
          end
          span(class: [ "text-sm font-semibold tabular-nums", progress_text_class(status) ]) do
            "#{@report.paid_percentage.round}%"
          end
        end
        Progress(value: @report.paid_percentage, class: [ "h-2", progress_indicator_class(status) ])
      end
    end
  end

  private

  def stat_card(label, value, value_class: nil)
    Card(class: "p-4 space-y-1") do
      p(class: "text-sm text-muted-foreground") { label }
      p(class: [ "text-2xl font-semibold break-words", value_class ]) do
        format_currency(value, currency: @report.currency)
      end
    end
  end

  def status
    @status ||= @report.payment_status
  end

  def status_badge_variant
    case status
    when :paid     then :success
    when :overpaid then :violet
    when :partial  then :amber
    else                :sky
    end
  end

  def unpaid_label
    @report.unpaid.negative? ? "Overpaid" : "Unpaid"
  end

  def paid_class
    @report.paid.positive? ? "text-green-600" : "text-muted-foreground"
  end

  def unpaid_class
    return "text-amber-600" if @report.unpaid.negative?
    @report.unpaid.positive? ? "text-destructive" : "text-green-600"
  end
end
