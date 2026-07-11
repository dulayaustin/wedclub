# frozen_string_literal: true

class Views::Shared::ContractForm < Views::Base
  def initialize(payable:, parent_param:, form_url:, form_id:)
    @payable      = payable
    @parent_param = parent_param
    @form_url     = form_url
    @form_id      = form_id
  end

  def view_template
    div(class: "space-y-6") do
      render Views::Shared::PayableSummary.new(payable: @payable)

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

        Button(type: :submit, variant: :primary, class: "w-full") { "Save" }
      end

      render Views::Shared::PaymentTermsList.new(payable: @payable)
    end
  end
end
