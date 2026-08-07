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
          controller: "contract-form",
          action:     "submit->contract-form#submit"
        }
      ) do
        input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
        input(type: :hidden, name: "form_id", value: @form_id)

        template(data: { contract_form_target: "toast" }) do
          div(class: "fixed bottom-4 right-4 z-50 transition duration-300 opacity-0 translate-y-2") do
            Alert(variant: :success, class: "shadow-lg w-auto") do
              div(class: "flex items-center gap-2") do
                heroicon "check-circle", variant: :outline, options: { class: "size-5 shrink-0" }
                AlertDescription { "Contract saved" }
              end
            end
          end
        end

        FormField do
          FormFieldLabel(for: "#{@parent_param}_contracts", class: "cursor-pointer") { "Contract Files" }
          render Views::Shared::ContractAttachment.new(payable: @payable, parent_param: @parent_param, form_id: @form_id)
          Input(
            id:       "#{@parent_param}_contracts",
            type:     :file,
            name:     "#{@parent_param}[contracts][]",
            multiple: true,
            required: true
          )
          FormFieldError { @payable.errors[:contracts].first }
        end

        div(data: { contract_form_target: "progress" }, class: "hidden space-y-1") do
          Progress(value: 0, class: "bg-blue-500/20 [&>*]:bg-blue-500", data: { contract_form_target: "bar" })
          div(class: "text-right text-xs text-muted-foreground", data: { contract_form_target: "percent" }) { "0%" }
        end

        Button(type: :submit, variant: :primary, class: "w-full", data: { contract_form_target: "submit" }) { "Save" }
      end

      render Views::Shared::PaymentTermsList.new(payable: @payable)
    end
  end
end
