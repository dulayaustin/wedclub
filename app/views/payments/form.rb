# frozen_string_literal: true

class Views::Payments::Form < Views::Base
  def initialize(payment:, payable:, payment_term: nil, form_id:)
    @payment      = payment
    @payable      = payable
    @payment_term = payment_term
    @form_id      = form_id
  end

  def view_template
    Form(
      action:  form_url,
      method:  :post,
      enctype: "multipart/form-data",
      id:      @form_id,
      class:   "space-y-4",
      data:    {
        controller: "turbo-dialog",
        action:     "turbo:submit-end->turbo-dialog#closeOnSuccess"
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @payment.persisted?

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "#{field_prefix}_amount", required: true) { "Amount" }
          div(class: "flex items-center gap-2") do
            span(class: "text-sm text-muted-foreground") { currency_symbol_for(@payable.currency) }
            Input(
              id:          "#{field_prefix}_amount",
              type:        :number,
              name:        "payment[amount]",
              value:       number_with_precision(@payment.amount || default_amount, precision: 2),
              placeholder: "0.00",
              step:        "0.01",
              min:         "0.01",
              required:    !@payment.persisted?,
              disabled:    @payment.persisted?
            )
          end
          if @payment.persisted?
            p(class: "text-xs text-muted-foreground") { "Amount can't be changed after recording." }
          end
          FormFieldError { @payment.errors[:amount].first }
        end

        FormField do
          FormFieldLabel(for: "#{field_prefix}_paid_at", required: true) { "Paid At" }
          Input(
            id:       "#{field_prefix}_paid_at",
            type:     :date,
            name:     "payment[paid_at]",
            value:    (@payment.paid_at || Date.current).to_s,
            required: true
          )
          FormFieldError { @payment.errors[:paid_at].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "#{field_prefix}_payment_method", required: true) { "Payment Method" }
          Select do
            SelectInput(
              name:     "payment[payment_method]",
              value:    @payment.payment_method.to_s,
              id:       "#{field_prefix}_payment_method",
              required: true
            )
            SelectTrigger do
              SelectValue(placeholder: "Select payment method", id: "#{field_prefix}_payment_method") do
                Payment::PAYMENT_METHOD_LABELS[@payment.payment_method]
              end
            end
            SelectContent(outlet_id: "#{field_prefix}_payment_method") do
              SelectGroup do
                Payment::PAYMENT_METHOD_LABELS.each do |key, label|
                  SelectItem(value: key) { label }
                end
              end
            end
          end
          FormFieldError { @payment.errors[:payment_method].first }
        end

        FormField do
          FormFieldLabel(for: "#{field_prefix}_paid_by") { "Paid By" }
          Input(
            id:          "#{field_prefix}_paid_by",
            type:        :text,
            name:        "payment[paid_by]",
            value:       @payment.paid_by.to_s,
            placeholder: "e.g. Couple, Bride's parents"
          )
          FormFieldError { @payment.errors[:paid_by].first }
        end
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_reference") { "Reference" }
        Input(
          id:          "#{field_prefix}_reference",
          type:        :text,
          name:        "payment[reference]",
          value:       @payment.reference.to_s,
          placeholder: "Transaction ID, receipt #, etc."
        )
        FormFieldError { @payment.errors[:reference].first }
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_notes") { "Notes" }
        Textarea(
          id:    "#{field_prefix}_notes",
          name:  "payment[notes]",
          rows:  3
        ) { @payment.notes.to_s }
        FormFieldError { @payment.errors[:notes].first }
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_receipt", class: "cursor-pointer") { "Receipt" }
        if @payment.persisted? && @payment.receipt.attached?
          div(class: "mb-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(@payment.receipt, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground"
            ) { @payment.receipt.filename.to_s }
            span(class: "ml-2 text-xs") { "(replace below)" }
          end
        end
        Input(
          id:     "#{field_prefix}_receipt",
          type:   :file,
          name:   "payment[receipt]",
          accept: "image/*,application/pdf"
        )
        FormFieldError { @payment.errors[:receipt].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def field_prefix
    @form_id.tr("-", "_")
  end

  def form_url
    if @payment.persisted?
      payment_path(@payment)
    elsif @payment_term
      payment_term_payments_path(@payment_term)
    elsif @payable.is_a?(EventSupplier)
      event_supplier_payments_path(@payable)
    elsif @payable.is_a?(EventVenue)
      event_venue_payments_path(@payable)
    end
  end

  def submit_label
    @payment.persisted? ? "Update Payment" : "Record Payment"
  end

  def default_amount
    return nil unless @payment_term
    remaining = @payment_term.remaining_amount
    return nil if remaining.nil? || remaining <= 0
    remaining
  end
end
