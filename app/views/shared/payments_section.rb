# frozen_string_literal: true

class Views::Shared::PaymentsSection < Views::Base
  def initialize(payable:, manageable: true)
    @payable = payable
    @manageable = manageable
    @terms   = @payable.payment_terms.includes(:payments).to_a
    @payments_by_term = @payable.payments.includes(:payment_term).order(:paid_at, :id).group_by(&:payment_term_id)
  end

  def view_template
    div(class: "space-y-6") do
      render_summary if show_summary?
      render_terms_section if @terms.any?
      render_unallocated_fallback if !show_summary? && unallocated_payments.any?
    end
  end

  private

  def render_summary
    total = @payable.payment_terms_total
    div(class: "rounded-lg border bg-card p-4 space-y-3") do
      div(class: "flex items-start justify-between gap-3") do
        div do
          p(class: "text-sm font-medium text-muted-foreground") { "Payments" }
          div(class: "mt-1 flex items-center gap-2") do
            p(class: "text-lg font-semibold") do
              plain "Paid #{format_currency(@payable.paid_amount, currency: @payable.currency)} of #{format_currency(total, currency: @payable.currency)}"
            end
            Badge(variant: status_variant(@payable.payment_status)) { @payable.payment_status.to_s.humanize }
          end
        end
        if @manageable
          Sheet do
            SheetTrigger do
              Button(variant: :outline, size: :sm, class: "gap-1.5 cursor-pointer") do
                heroicon "plus", variant: :outline, options: { class: "size-4" }
                plain "Record Payment"
              end
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Record Payment" }
              end
              SheetMiddle do
                render Views::Payments::Form.new(
                  payment: Payment.new,
                  payable: @payable,
                  form_id: "payment-add-form-#{payable_kind}-#{@payable.id}"
                )
              end
            end
          end
        end
      end

      if total.present? && total.positive?
        Progress(value: @payable.paid_amount / total * 100, class: "h-2 #{progress_indicator_class(@payable.payment_status)}")
      end

      if unallocated_payments.any?
        div(class: "border-t pt-3 space-y-2") do
          p(class: "text-xs font-medium text-muted-foreground") { @terms.any? ? "Other Payments" : "Payment History" }
          unallocated_payments.each { |p| render_payment_row(p) }
        end
      end
    end
  end

  def render_terms_section
    div(class: "space-y-3") do
      p(class: "text-sm font-medium text-muted-foreground") { "Payment Terms" }
      @terms.each { |term| render_term_card(term) }
    end
  end

  def render_term_card(term)
    payments = @payments_by_term[term.id] || []
    overdue  = term_overdue?(term)
    div(id: "payment-term-#{term.id}", class: "rounded-lg border bg-card p-4 space-y-3") do
      div(class: "flex items-start justify-between gap-3") do
        div(class: "space-y-1") do
          p(class: "text-sm font-medium") { term.description.presence || "—" }
          p(class: "text-xs #{overdue ? 'text-destructive font-medium' : 'text-muted-foreground'}") do
            plain "Due #{format_event_date(term.due_date, zone: term.time_zone).presence || '—'}"
            plain " · Overdue" if overdue
          end
        end
        div(class: "flex flex-col items-end gap-1") do
          Badge(variant: status_variant(term.payment_status)) { term.payment_status.to_s.humanize }
          p(class: "text-sm font-medium") do
            plain "#{format_currency(term.paid_amount, currency: term.currency)} / #{format_currency(term.absolute_amount, currency: term.currency).presence || '—'}"
          end
        end
      end

      total = term.absolute_amount
      if total.present? && total.positive?
        indicator = overdue ? "[&>*]:bg-destructive" : progress_indicator_class(term.payment_status)
        Progress(value: term.paid_amount / total * 100, class: "h-1.5 #{indicator}")
      end

      if payments.any?
        div(class: "border-t pt-3 space-y-2") do
          payments.each { |p| render_payment_row(p) }
        end
      end

      if @manageable
        div(class: "flex justify-center") do
          Sheet do
            SheetTrigger do
              Button(variant: :outline, size: :sm, class: "gap-1.5 cursor-pointer") do
                heroicon "plus", variant: :outline, options: { class: "size-4" }
                plain "Record Payment"
              end
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Record Payment" }
              end
              SheetMiddle do
                render Views::Payments::Form.new(
                  payment:      Payment.new,
                  payable:      @payable,
                  payment_term: term,
                  form_id:      "payment-add-form-term-#{term.id}"
                )
              end
            end
          end
        end
      end
    end
  end

  def render_unallocated_fallback
    div(class: "rounded-lg border bg-card p-4 space-y-2") do
      p(class: "text-sm font-medium text-muted-foreground") { "Payment History" }
      div(class: "space-y-2") do
        unallocated_payments.each { |p| render_payment_row(p) }
      end
    end
  end

  def render_payment_row(payment)
    div(id: "payment-row-#{payment.id}", class: "flex items-start justify-between gap-3 text-sm") do
      div(class: "space-y-0.5") do
        div(class: "flex items-center gap-2") do
          span(class: "font-medium") { format_currency(payment.amount, currency: payment.currency) }
          span(class: "text-muted-foreground") { format_event_date(payment.paid_at, zone: payment.time_zone) }
        end
        subtitle = payment_subtitle(payment)
        p(class: "text-xs text-muted-foreground") { subtitle } if subtitle.present?
        p(class: "text-xs text-muted-foreground") { payment.notes.to_s.truncate(80) } if payment.notes.present?
        if payment.receipt.attached?
          a(
            href:   rails_blob_path(payment.receipt, disposition: :attachment),
            target: "_blank",
            class:  "text-xs underline hover:text-foreground"
          ) { payment.receipt.filename.to_s }
        end
      end
      if @manageable
        div(class: "flex items-center gap-1") do
          Sheet do
            SheetTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer", aria: { label: "Edit" }) do
                    heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Edit" }
              end
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Payment" }
              end
              SheetMiddle do
                render Views::Payments::Form.new(
                  payment:      payment,
                  payable:      @payable,
                  payment_term: payment.payment_term,
                  form_id:      "payment-edit-form-#{payment.id}"
                )
              end
            end
          end

          AlertDialog do
            AlertDialogTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer text-destructive hover:text-destructive", aria: { label: "Delete" }) do
                    heroicon "trash", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Delete" }
              end
            end
            AlertDialogContent do
              AlertDialogHeader do
                AlertDialogTitle { "Delete payment?" }
                AlertDialogDescription do
                  plain "This will permanently delete the #{format_currency(payment.amount, currency: payment.currency)} payment on #{format_event_date(payment.paid_at, zone: payment.time_zone)}."
                end
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(
                  action: payment_path(payment),
                  method: :post,
                  data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
                ) do
                  input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                  input(type: :hidden, name: "_method", value: "delete")
                  Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
                end
              end
            end
          end
        end
      end
    end
  end

  def payment_subtitle(payment)
    parts = []
    parts << Payment::PAYMENT_METHOD_LABELS[payment.payment_method] if payment.payment_method.present?
    parts << payment.reference      if payment.reference.present?
    parts << payment.paid_by        if payment.paid_by.present?
    parts.join(" · ")
  end

  def unallocated_payments
    @unallocated_payments ||= @payments_by_term[nil] || []
  end

  def show_summary?
    @payable.actual_cost.present?
  end

  def payable_kind
    case @payable
    when EventSupplier then "supplier"
    when EventVenue    then "venue"
    end
  end

  def progress_indicator_class(status)
    case status
    when :paid    then "[&>*]:bg-green-600"
    when :partial then "[&>*]:bg-amber-500"
    else               "[&>*]:bg-sky-500"
    end
  end

  def term_overdue?(term)
    term.due_date.present? && term.due_date < Date.current && term.payment_status != :paid
  end

  def status_variant(status)
    case status
    when :paid    then :success
    when :partial then :warning
    when :unpaid  then :destructive
    else :outline
    end
  end
end
