# frozen_string_literal: true

class Views::Shared::PaymentsSection < Views::Base
  def initialize(payable:, manageable: true)
    @payable = payable
    @manageable = manageable
    @terms   = @payable.payment_terms.includes(:remittances).sort_by(&:due_date_sort_key)
    @payments_by_term = @payable.remittances.includes(:payment_term).order(:paid_at, :id).group_by(&:payment_term_id)
  end

  def view_template
    div(class: "space-y-6") do
      if @terms.any?
        render_terms_section
      elsif @manageable
        render_setup_prompt
      end
      render_summary if show_summary?
      render_unallocated_fallback if !show_summary? && unallocated_payments.any?
    end
  end

  private

  def render_setup_prompt
    Card(id: "payment-terms-setup-#{@payable.payable_kind}-#{@payable.id}") do
      CardHeader(class: "flex flex-row items-start gap-4 space-y-0") do
        div(class: "flex size-10 shrink-0 items-center justify-center rounded-full bg-primary/10 text-primary") do
          heroicon "calendar-days", variant: :outline, options: { class: "size-5" }
        end
        div(class: "space-y-1.5") do
          CardTitle(class: "text-base") { "Set up payment terms" }
          CardDescription do
            plain "Schedule how the #{format_currency(@payable.actual_cost, currency: @payable.currency)} will be paid. "
            plain "Each term gets a due date, so upcoming payments stay visible and you're reminded before they're due. "
            plain "Payments are recorded against a term."
          end
        end
      end
      CardFooter(class: "justify-end") do
        payment_terms_sheet do
          SheetTrigger do
            Button(variant: :primary, size: :sm, class: "gap-1.5") do
              heroicon "plus", variant: :outline, options: { class: "size-4" }
              plain "Add Payment Terms"
            end
          end
        end
      end
    end
  end

  def render_summary
    total = @payable.payment_terms_total
    show_progress = total.present? && total.positive?

    Card do
      CardHeader(class: "space-y-1.5") do
        CardTitle(class: "text-base") { "Total Payments" }
        div(class: "flex items-center gap-2") do
          CardDescription(class: "text-lg font-semibold text-foreground") do
            plain "Paid #{format_currency(@payable.paid_amount, currency: @payable.currency)} of #{format_currency(total, currency: @payable.currency)}"
          end
          Badge(variant: status_variant(@payable.payment_status)) { @payable.payment_status.to_s.humanize }
        end
      end

      if show_progress || unallocated_payments.any?
        CardContent(class: "space-y-3") do
          if show_progress
            Progress(value: @payable.paid_amount / total * 100, class: "*:h-2 #{progress_indicator_class(@payable.payment_status)}")
          end

          if unallocated_payments.any?
            div(class: "border-t pt-3 space-y-2") do
              p(class: "text-sm font-medium text-muted-foreground") { @terms.any? ? "Other Payments" : "Payment History" }
              render_payment_list(unallocated_payments)
            end
          end
        end
      end
    end
  end

  def render_terms_section
    div(class: "space-y-3") do
      div(class: "flex items-center justify-between gap-3") do
        p(class: "text-base font-semibold") { "Payment Terms" }
        if @manageable
          payment_terms_sheet do
            SheetTrigger do
              Button(variant: :ghost, size: :sm, class: "gap-1.5") do
                heroicon "adjustments-horizontal", variant: :outline, options: { class: "size-4" }
                plain "Manage Terms"
              end
            end
          end
        end
      end
      render_unscheduled_alert if @manageable && unscheduled_amount.positive?
      @terms.each { |term| render_term_card(term) }
    end
  end

  def render_unscheduled_alert
    Alert(variant: :warning, id: "payment-terms-unscheduled-#{@payable.payable_kind}-#{@payable.id}") do
      heroicon "exclamation-triangle", variant: :outline, options: { class: "size-4" }
      AlertTitle { "#{format_currency(unscheduled_amount, currency: @payable.currency)} isn't scheduled yet" }
      AlertDescription do
        plain "Your payment terms don't cover the full actual cost. Add a term for the rest so its due date is tracked."
      end
    end
  end

  def payment_terms_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Shared::PaymentTermsList.frame_id(@payable),
      src:      payment_terms_panel_path,
      title:    "Payment Terms"
    ), &trigger
  end

  def payment_terms_panel_path
    case @payable
    when EventSupplier then event_supplier_payment_terms_path(@payable)
    when EventVenue    then event_venue_payment_terms_path(@payable)
    end
  end

  def render_term_card(term)
    payments      = @payments_by_term[term.id] || []
    overdue       = term_overdue?(term)
    total         = term.absolute_amount
    show_progress = total.present? && total.positive?

    Card(id: "payment-term-#{term.id}") do
      CardHeader(class: "flex flex-row items-start justify-between gap-3 space-y-0") do
        div(class: "space-y-1") do
          CardTitle(class: "text-base font-medium") { term.description.presence || "—" }
          CardDescription(class: overdue ? "text-destructive font-medium" : "text-muted-foreground") do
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

      if show_progress || payments.any?
        CardContent(class: "space-y-3") do
          if show_progress
            indicator = overdue ? "[&>*>*]:bg-destructive" : progress_indicator_class(term.payment_status)
            Progress(value: term.paid_amount / total * 100, class: "h-1.5 #{indicator}")
          end

          if payments.any?
            div(class: "border-t pt-3") do
              render_payment_list(payments)
            end
          end
        end
      end

      if @manageable && term.payment_status != :paid
        CardFooter(class: "flex justify-center") do
          render_record_payment_dialog(payment_term: term)
        end
      end
    end
  end

  def render_unallocated_fallback
    Card do
      CardHeader do
        CardTitle(class: "text-base") { "Payment History" }
      end
      CardContent do
        render_payment_list(unallocated_payments)
      end
    end
  end

  def render_record_payment_dialog(payment_term:)
    Dialog do
      DialogTrigger do
        Button(variant: :outline, size: :sm, class: "gap-1.5") do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Record Payment"
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Record Payment" }
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::Remittances::Form.new(
              remittance:   Remittance.new,
              payable:      @payable,
              payment_term: payment_term
            )
          end
        end
      end
    end
  end

  def render_payment_list(payments)
    div(class: "divide-y") do
      payments.each { |payment| render_payment_row(payment) }
    end
  end

  def render_payment_row(payment)
    div(id: "remittance-row-#{payment.id}", class: "flex items-start justify-between gap-3 py-2 text-sm first:pt-0 last:pb-0") do
      div(class: "min-w-0 space-y-0.5") do
        div(class: "flex items-center gap-2") do
          span(class: "font-medium") { format_currency(payment.amount, currency: payment.currency) }
          render_paid_on(payment)
        end
        subtitle = payment_subtitle(payment)
        p(class: "text-xs text-muted-foreground") { subtitle } if subtitle.present?
        if payment.receipt.attached?
          render Views::Shared::AttachmentDialog.new(
            attachment:    payment.receipt,
            trigger_class: "text-xs"
          )
        end
      end
      if @manageable || payment.notes.present?
        div(class: "flex min-w-0 flex-col items-end gap-1") do
          render_payment_actions(payment) if @manageable
          if payment.notes.present?
            p(class: "text-right text-xs text-muted-foreground whitespace-pre-line break-words") { payment.notes }
          end
        end
      end
    end
  end

  def render_paid_on(payment)
    label = "Paid at #{format_event_date(payment.paid_at, zone: payment.time_zone)}"

    Tooltip do
      TooltipTrigger(class: "flex items-center cursor-help", tabindex: "0") do
        heroicon "banknotes", variant: :outline, options: { class: "size-4 shrink-0 text-success" }
        span(class: "sr-only") { label }
      end
      TooltipContent { label }
    end
  end

  def render_payment_actions(payment)
    div(class: "flex items-center gap-1") do
      Dialog do
        DialogTrigger do
          Tooltip do
            TooltipTrigger do
              Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit" }) do
                heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "Edit" }
          end
        end
        DialogContent do
          DialogHeader do
            DialogTitle { "Edit Payment" }
          end
          DialogMiddle do
            render Views::Shared::LazyDialogBody.new do
              render Views::Remittances::Form.new(
                remittance:   payment,
                payable:      @payable,
                payment_term: payment.payment_term
              )
            end
          end
        end
      end

      AlertDialog do
        AlertDialogTrigger do
          Tooltip do
            TooltipTrigger do
              Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete" }) do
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
              action: remittance_path(payment),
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

  def payment_subtitle(payment)
    parts = []
    parts << Remittance::PAYMENT_METHOD_LABELS[payment.payment_method] if payment.payment_method.present?
    parts << payment.reference      if payment.reference.present?
    parts << payment.paid_by        if payment.paid_by.present?
    parts.join(" · ")
  end

  def unallocated_payments
    @unallocated_payments ||= @payments_by_term[nil] || []
  end

  def show_summary?
    @payable.actual_cost.present? && (@terms.any? || unallocated_payments.any?)
  end

  def unscheduled_amount
    @unscheduled_amount ||= (@payable.actual_cost.to_d - @terms.sum { |term| term.absolute_amount.to_d }).round(2)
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
