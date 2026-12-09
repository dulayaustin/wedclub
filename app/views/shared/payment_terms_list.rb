# frozen_string_literal: true

class Views::Shared::PaymentTermsList < Views::Base
  def self.dom_id(payable) = "payment-terms-list-#{payable.payable_kind}-#{payable.id}"

  def self.frame_id(payable) = "#{dom_id(payable)}-frame"

  def initialize(payable:)
    @payable = payable
    @terms   = @payable.payment_terms.sort_by(&:due_date_sort_key)
  end

  def view_template
    Card(id: self.class.dom_id(@payable), class: "space-y-3 p-4") do
      div(class: "flex items-center justify-between gap-3") do
        span(class: "text-sm font-medium") { "Payment Terms" }
        remaining = initial_remaining
        div(class: "flex items-center gap-1") do
          span(class: "text-xs #{remaining_color_class(remaining)}") do
            plain "Remaining: "
            plain format_currency(remaining, currency: @payable.currency)
          end
          remaining_info_tooltip
        end
      end

      div(class: "flex justify-end mt-2") do
        render_add_dialog
      end

      if @terms.any?
        div(class: "space-y-2") do
          @terms.each { |term| render_term_row(term) }
        end
      else
        div(class: "space-y-1 text-sm text-muted-foreground") do
          p { "No payment terms yet." }
          p { "Split the actual cost into scheduled payments, like a 50% downpayment on booking and the balance a month before the event. Add a single 100% term if it's paid in one go." }
        end
      end
    end
  end

  private

  def render_term_row(term)
    Card(class: "flex items-start justify-between gap-3 shadow-none bg-muted/30 p-3") do
      div(class: "space-y-0.5") do
        p(class: "text-sm font-medium") { term.description.presence || "—" }
        p(class: "text-xs text-muted-foreground") do
          plain "Due #{format_event_date(term.due_date, zone: term.time_zone).presence || '—'}"
        end
      end
      div(class: "flex items-start gap-2") do
        div(class: "text-right") do
          p(class: "text-sm font-medium") do
            plain format_currency(term.absolute_amount, currency: term.currency).presence || "—"
          end
        end
        render_edit_dialog(term)
        render_delete_dialog(term)
      end
    end
  end

  def render_add_dialog
    Dialog do
      DialogTrigger do
        Button(
          type:    :button,
          variant: :outline,
          size:    :sm,
          class:   "gap-1.5"
        ) do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Add Payment Term"
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Add Payment Term" }
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::PaymentTerms::Form.new(
              payment_term: PaymentTerm.new,
              payable:      @payable
            )
          end
        end
      end
    end
  end

  def render_edit_dialog(term)
    Dialog do
      DialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit payment term" }) do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Edit Payment Term" }
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::PaymentTerms::Form.new(
              payment_term: term,
              payable:      @payable
            )
          end
        end
      end
    end
  end

  def render_delete_dialog(term)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete payment term" }) do
          heroicon "trash", variant: :outline, options: { class: "size-4" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Delete payment term?" }
          AlertDialogDescription do
            plain "This will permanently delete the #{format_currency(term.absolute_amount, currency: term.currency).presence || 'payment'} term."
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(
            action: payment_term_path(term),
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

  def initial_remaining
    allocated = @terms.sum { |t| t.absolute_amount.to_f }
    @payable.actual_cost.to_f - allocated
  end
end
