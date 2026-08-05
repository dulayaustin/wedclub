# frozen_string_literal: true

class Views::FinancialReports::PaymentsTable < Views::Base
  HEAD = "h-8 px-3 text-xs font-medium uppercase tracking-wide text-muted-foreground"

  def initialize(line:, currency:)
    @line     = line
    @currency = currency
  end

  def view_template
    if @line.payments.any?
      render_table
    else
      div(class: "rounded-md border border-dashed px-4 py-6 text-center") do
        Text(size: "2", weight: "muted") { "No payments recorded yet." }
      end
    end
  end

  private

  def render_table
    div(class: "w-fit max-w-full rounded-md border") do
      Table(class: "w-auto text-sm") do
        TableHeader(class: "bg-muted/50") do
          TableRow do
            TableHead(class: "#{HEAD} whitespace-nowrap") { "Date" }
            TableHead(class: "#{HEAD} whitespace-nowrap text-right") { "Amount" }
            TableHead(class: "#{HEAD} hidden md:table-cell whitespace-nowrap") { "Method" }
            TableHead(class: "#{HEAD} hidden md:table-cell whitespace-nowrap") { "Reference" }
            TableHead(class: "#{HEAD} hidden md:table-cell whitespace-nowrap") { "Paid By" }
          end
        end
        TableBody do
          @line.payments.each { |payment| render_row(payment) }
        end
        TableFooter(class: "bg-transparent") do
          TableRow(class: "hover:bg-transparent") do
            TableCell(class: "px-3 text-xs text-muted-foreground") do
              "#{@line.payments.size} #{'payment'.pluralize(@line.payments.size)}"
            end
            TableCell(class: [ "px-3 text-right tabular-nums font-semibold", paid_amount_class(@line.paid) ]) do
              format_currency(@line.paid, currency: @currency)
            end
            TableCell(class: "hidden md:table-cell", colspan: 3)
          end
        end
      end
    end
  end

  def render_row(payment)
    TableRow do
      TableCell(class: "px-3 align-top md:align-middle whitespace-nowrap") do
        div { format_event_date(payment.paid_at, zone: payment.time_zone) }
        div(class: "md:hidden mt-1 text-xs text-muted-foreground") do
          plain method_label(payment)
          if payment.reference.present?
            plain " · "
            span(class: "font-mono") { payment.reference }
          end
        end
      end
      TableCell(class: "px-3 text-right tabular-nums font-medium align-top md:align-middle") do
        format_currency(payment.amount, currency: @currency)
      end
      TableCell(class: "px-3 hidden md:table-cell whitespace-nowrap") { method_label(payment) }
      TableCell(class: "px-3 hidden md:table-cell whitespace-nowrap") do
        if payment.reference.present?
          span(class: "font-mono text-xs") { payment.reference }
        else
          span(class: "text-muted-foreground") { "—" }
        end
      end
      TableCell(class: "px-3 hidden md:table-cell whitespace-nowrap") do
        span(class: payment.paid_by.present? ? nil : "text-muted-foreground") do
          payment.paid_by.presence || "—"
        end
      end
    end
  end

  def method_label(payment)
    Remittance::PAYMENT_METHOD_LABELS.fetch(payment.payment_method, "—")
  end
end
