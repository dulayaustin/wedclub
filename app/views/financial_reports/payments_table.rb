# frozen_string_literal: true

class Views::FinancialReports::PaymentsTable < Views::Base
  def initialize(line:, currency:)
    @line     = line
    @currency = currency
  end

  def view_template
    if @line.payments.any?
      render_table
    else
      Text(size: "2", weight: "muted") { "No payments recorded yet." }
    end
  end

  private

  def render_table
    Table do
      TableHeader do
        TableRow do
          TableHead { "Date" }
          TableHead(class: "text-right") { "Amount" }
          TableHead(class: "hidden md:table-cell") { "Method" }
          TableHead(class: "hidden md:table-cell") { "Reference" }
          TableHead(class: "hidden md:table-cell") { "Paid By" }
        end
      end
      TableBody do
        @line.payments.each { |payment| render_row(payment) }
      end
    end
  end

  def render_row(payment)
    TableRow do
      TableCell(class: "align-top md:align-middle") do
        div { format_event_date(payment.paid_at, zone: payment.time_zone) }
        div(class: "md:hidden mt-1 text-xs text-muted-foreground") { method_label(payment) }
      end
      TableCell(class: "text-right tabular-nums align-top md:align-middle") do
        format_currency(payment.amount, currency: @currency)
      end
      TableCell(class: "hidden md:table-cell") { method_label(payment) }
      TableCell(class: "hidden md:table-cell") { payment.reference.presence || "—" }
      TableCell(class: "hidden md:table-cell") { payment.paid_by.presence || "—" }
    end
  end

  def method_label(payment)
    Remittance::PAYMENT_METHOD_LABELS.fetch(payment.payment_method, "—")
  end
end
