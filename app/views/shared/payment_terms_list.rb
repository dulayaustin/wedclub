# frozen_string_literal: true

class Views::Shared::PaymentTermsList < Views::Base
  def initialize(payable:)
    @payable = payable
    @terms   = @payable.payment_terms.to_a
  end

  def view_template
    div(id: dom_id, class: "space-y-3 rounded-lg border p-4") do
      div(class: "flex items-center justify-between gap-3") do
        div(class: "flex items-center gap-3") do
          span(class: "text-sm font-medium") { "Payment Terms" }
          remaining = initial_remaining
          div(class: "flex items-center gap-1") do
            span(class: "text-xs #{remaining_color_class(remaining)}") do
              plain "Remaining: "
              plain format_currency(remaining, currency: @payable.currency)
            end
            Tooltip do
              TooltipTrigger do
                span(class: "cursor-help text-muted-foreground hover:text-foreground") do
                  heroicon "information-circle", variant: :outline, options: { class: "size-4" }
                end
              end
              TooltipContent(class: "max-w-xs whitespace-normal") do
                "Remaining compares the Actual Cost against the total of the payment terms added here. It does not reflect actual payments recorded."
              end
            end
          end
        end
        render_add_dialog
      end

      if @terms.any?
        div(class: "space-y-2") do
          @terms.each { |term| render_term_row(term) }
        end
      else
        p(class: "text-sm text-muted-foreground") { "No payment terms yet." }
      end
    end
  end

  private

  def render_term_row(term)
    div(class: "flex items-start justify-between gap-3 rounded-md border bg-muted/30 p-3") do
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
        Button(variant: :outline, size: :sm, class: "cursor-pointer") { "Add Payment Term" }
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Add Payment Term" }
        end
        DialogMiddle do
          render Views::PaymentTerms::Form.new(
            payment_term: PaymentTerm.new,
            payable:      @payable,
            form_id:      "payment-term-form-new-#{payable_kind}-#{@payable.id}"
          )
        end
      end
    end
  end

  def render_edit_dialog(term)
    Dialog do
      DialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer", aria: { label: "Edit payment term" }) do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Edit Payment Term" }
        end
        DialogMiddle do
          render Views::PaymentTerms::Form.new(
            payment_term: term,
            payable:      @payable,
            form_id:      "payment-term-form-#{term.id}"
          )
        end
      end
    end
  end

  def render_delete_dialog(term)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer text-destructive hover:text-destructive", aria: { label: "Delete payment term" }) do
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

  def dom_id
    "payment-terms-list-#{payable_kind}-#{@payable.id}"
  end

  def payable_kind
    @payable.is_a?(EventSupplier) ? "supplier" : "venue"
  end

  def initial_remaining
    allocated = @terms.sum { |t| t.absolute_amount.to_f }
    @payable.actual_cost.to_f - allocated
  end

  def remaining_color_class(value)
    if value.negative?
      "text-red-600"
    elsif value.positive?
      "text-amber-600"
    else
      "text-green-600"
    end
  end
end
