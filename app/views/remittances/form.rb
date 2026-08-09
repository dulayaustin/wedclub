# frozen_string_literal: true

class Views::Remittances::Form < Views::Base
  def self.dom_id(remittance:, payable:, payment_term: nil)
    return "remittance-edit-form-#{remittance.id}" if remittance.persisted?
    return "remittance-add-form-term-#{payment_term.id}" if payment_term
    "remittance-add-form-#{payable.payable_kind}-#{payable.id}"
  end

  def initialize(remittance:, payable:, payment_term: nil)
    @remittance   = remittance
    @payable      = payable
    @payment_term = payment_term
    @form_id      = self.class.dom_id(remittance: remittance, payable: payable, payment_term: payment_term)
  end

  def view_template
    Form(
      action:  form_url,
      method:  :post,
      enctype: "multipart/form-data",
      id:      @form_id,
      class:   "space-y-4",
      data:    {
        controller: "turbo-dialog attachment-form",
        action:     "submit->attachment-form#submit attachment-form:success->turbo-dialog#closeOnSuccess"
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @remittance.persisted?

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "#{field_prefix}_amount", required: true) { "Amount" }
          div(class: "flex items-center gap-2") do
            span(class: "text-sm text-muted-foreground") { currency_symbol_for(@payable.currency) }
            Input(
              id:          "#{field_prefix}_amount",
              type:        :number,
              name:        "remittance[amount]",
              value:       number_with_precision(@remittance.amount || default_amount, precision: 2),
              placeholder: "0.00",
              step:        "0.01",
              min:         "0.01",
              required:    !@remittance.persisted?,
              disabled:    @remittance.persisted?
            )
          end
          if @remittance.persisted?
            p(class: "text-xs text-muted-foreground") { "Amount can't be changed after recording." }
          end
          FormFieldError { @remittance.errors[:amount].first }
        end

        FormField do
          FormFieldLabel(for: "#{field_prefix}_paid_at", required: true) { "Paid At" }
          Input(
            id:       "#{field_prefix}_paid_at",
            type:     :date,
            name:     "remittance[paid_at]",
            value:    (@remittance.paid_at || Date.current).to_s,
            required: true
          )
          FormFieldError { @remittance.errors[:paid_at].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "#{field_prefix}_payment_method", required: true) { "Payment Method" }
          Select do
            SelectInput(
              name:     "remittance[payment_method]",
              value:    @remittance.payment_method.to_s,
              id:       "#{field_prefix}_payment_method",
              required: true
            )
            SelectTrigger do
              SelectValue(placeholder: "Select payment method", id: "#{field_prefix}_payment_method") do
                Remittance::PAYMENT_METHOD_LABELS[@remittance.payment_method]
              end
            end
            SelectContent(outlet_id: "#{field_prefix}_payment_method") do
              SelectGroup do
                Remittance::PAYMENT_METHOD_LABELS.each do |key, label|
                  SelectItem(value: key) { label }
                end
              end
            end
          end
          FormFieldError { @remittance.errors[:payment_method].first }
        end

        FormField do
          FormFieldLabel(for: "#{field_prefix}_paid_by") { "Paid By" }
          Input(
            id:          "#{field_prefix}_paid_by",
            type:        :text,
            name:        "remittance[paid_by]",
            value:       @remittance.paid_by.to_s,
            placeholder: "e.g. Couple, Bride's parents"
          )
          FormFieldError { @remittance.errors[:paid_by].first }
        end
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_reference") { "Reference" }
        Input(
          id:          "#{field_prefix}_reference",
          type:        :text,
          name:        "remittance[reference]",
          value:       @remittance.reference.to_s,
          placeholder: "Transaction ID, receipt #, etc."
        )
        FormFieldError { @remittance.errors[:reference].first }
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_notes") { "Notes" }
        Textarea(
          id:    "#{field_prefix}_notes",
          name:  "remittance[notes]",
          rows:  3
        ) { @remittance.notes.to_s }
        FormFieldError { @remittance.errors[:notes].first }
      end

      FormField do
        FormFieldLabel(for: "#{field_prefix}_receipt", class: "cursor-pointer") { "Receipt" }
        if @remittance.persisted? && @remittance.receipt.attached?
          div(class: "mb-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(@remittance.receipt, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground"
            ) { @remittance.receipt.filename.to_s }
            span(class: "ml-2 text-xs") { "(replace below)" }
          end
        end
        Input(
          id:     "#{field_prefix}_receipt",
          type:   :file,
          name:   "remittance[receipt]",
          accept: "image/*,application/pdf"
        )
        FormFieldError { @remittance.errors[:receipt].first }
      end

      div(data: { attachment_form_target: "progress" }, class: "hidden space-y-1") do
        Progress(value: 0, class: "bg-blue-500/20 [&>*]:bg-blue-500", data: { attachment_form_target: "bar" })
        div(class: "text-right text-xs text-muted-foreground", data: { attachment_form_target: "percent" }) { "0%" }
      end

      Button(type: :submit, variant: :primary, class: "w-full", data: { attachment_form_target: "submit" }) { submit_label }
    end
  end

  private

  def field_prefix
    @form_id.tr("-", "_")
  end

  def form_url
    if @remittance.persisted?
      remittance_path(@remittance)
    elsif @payment_term
      payment_term_remittances_path(@payment_term)
    elsif @payable.is_a?(EventSupplier)
      event_supplier_remittances_path(@payable)
    elsif @payable.is_a?(EventVenue)
      event_venue_remittances_path(@payable)
    end
  end

  def submit_label
    @remittance.persisted? ? "Update Payment" : "Record Payment"
  end

  def default_amount
    return nil unless @payment_term
    remaining = @payment_term.remaining_amount
    return nil if remaining.nil? || remaining <= 0
    remaining
  end
end
