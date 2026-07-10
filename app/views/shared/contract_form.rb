# frozen_string_literal: true

class Views::Shared::ContractForm < Views::Base
  def initialize(payable:, parent_param:, form_url:, form_id:)
    @payable      = payable
    @parent_param = parent_param
    @form_url     = form_url
    @form_id      = form_id
  end

  def view_template
    Form(
      action:  @form_url,
      method:  :post,
      enctype: "multipart/form-data",
      id:      @form_id,
      class:   "space-y-4",
      data:    {
        controller: "turbo-sheet",
        action:     "turbo:submit-end->turbo-sheet#closeOnSuccess"
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      # Carries the record's total for the payment-terms JS (percentage math and the
      # "Remaining" indicator read `input[name$="[actual_cost]"]` within the form).
      # Not permitted by the contract controller, so it is never persisted here.
      input(type: :hidden, name: "#{@parent_param}[actual_cost]", value: @payable.actual_cost.to_s)

      FormField do
        FormFieldLabel(for: "#{@parent_param}_contract", class: "cursor-pointer") { "Contract" }
        if @payable.persisted? && @payable.contract.attached?
          div(class: "mb-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(@payable.contract, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground"
            ) { @payable.contract.filename.to_s }
            span(class: "ml-2 text-xs") { "(replace below)" }
          end
        end
        Input(
          id:   "#{@parent_param}_contract",
          type: :file,
          name: "#{@parent_param}[contract]"
        )
        FormFieldError { @payable.errors[:contract].first }
      end

      render Views::Shared::PaymentTermsSection.new(
        payable:      @payable,
        parent_param: @parent_param
      )

      Button(type: :submit, variant: :primary, class: "w-full") { "Save" }
    end
  end
end
