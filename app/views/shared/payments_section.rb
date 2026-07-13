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
      render_unallocated_section if show_unallocated?
      render_no_terms_payments if @terms.empty? && all_payments.any?
    end
  end

  private

  def render_summary
    div(class: "rounded-lg border bg-card p-4") do
      div(class: "flex items-start justify-between gap-3") do
        div do
          p(class: "text-sm font-medium text-muted-foreground") { "Payments" }
          div(class: "mt-1 flex items-center gap-2") do
            p(class: "text-lg font-semibold") do
              plain "Paid #{format_currency(@payable.paid_amount, currency: @payable.currency)} of #{format_currency(@payable.payment_terms_total, currency: @payable.currency)}"
            end
            Badge(variant: status_variant(@payable.payment_status)) { @payable.payment_status.to_s.humanize }
          end
        end
        if @manageable
          Sheet do
            SheetTrigger do
              Button(variant: :outline, size: :sm) { "Record Payment" }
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
    div(id: "payment-term-#{term.id}", class: "rounded-lg border bg-card p-4 space-y-3") do
      div(class: "flex items-start justify-between gap-3") do
        div(class: "space-y-1") do
          p(class: "text-sm font-medium") { term.description.presence || "—" }
          p(class: "text-xs text-muted-foreground") do
            plain "Due #{format_event_date(term.due_date, zone: term.time_zone).presence || '—'}"
          end
        end
        div(class: "flex flex-col items-end gap-1") do
          Badge(variant: status_variant(term.payment_status)) { term.payment_status.to_s.humanize }
          p(class: "text-sm font-medium") do
            plain "#{format_currency(term.paid_amount, currency: term.currency)} / #{format_currency(term.absolute_amount, currency: term.currency).presence || '—'}"
          end
        end
      end

      if payments.any?
        div(class: "border-t pt-3 space-y-2") do
          payments.each { |p| render_payment_row(p) }
        end
      end

      if @manageable
        div do
          Sheet do
            SheetTrigger do
              Button(variant: :ghost, size: :sm) { "Record Payment" }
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

  def render_unallocated_section
    payments = @payments_by_term[nil] || []
    return if payments.empty?

    div(class: "rounded-lg border bg-card p-4 space-y-2") do
      p(class: "text-sm font-medium text-muted-foreground") { "Unallocated Payments" }
      div(class: "space-y-2") do
        payments.each { |p| render_payment_row(p) }
      end
    end
  end

  def render_no_terms_payments
    div(class: "rounded-lg border bg-card p-4 space-y-2") do
      p(class: "text-sm font-medium text-muted-foreground") { "Payment History" }
      div(class: "space-y-2") do
        all_payments.each { |p| render_payment_row(p) }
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
              Button(variant: :ghost, size: :sm) { "Edit" }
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
              Button(variant: :ghost, size: :sm) { "Delete" }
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

  def all_payments
    @all_payments ||= @payments_by_term.values.flatten.sort_by { |p| [ p.paid_at, p.id ] }
  end

  def show_summary?
    @payable.actual_cost.present?
  end

  def show_unallocated?
    @terms.any? && (@payments_by_term[nil] || []).any?
  end

  def payable_kind
    case @payable
    when EventSupplier then "supplier"
    when EventVenue    then "venue"
    end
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
