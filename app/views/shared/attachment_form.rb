# frozen_string_literal: true

class Views::Shared::AttachmentForm < Views::Base
  def initialize(payable:, parent_param:, attachment_name:, label:, form_url:, form_id:)
    @payable         = payable
    @parent_param    = parent_param
    @attachment_name = attachment_name
    @label           = label
    @form_url        = form_url
    @form_id         = form_id
  end

  def view_template
    Form(
      action:  @form_url,
      method:  :post,
      enctype: "multipart/form-data",
      id:      @form_id,
      class:   "space-y-4",
      data:    {
        controller: "attachment-form",
        action:     "submit->attachment-form#submit"
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "form_id", value: @form_id)

      FormField do
        FormFieldLabel(for: field_id, class: "cursor-pointer") { @label }
        render Views::Shared::AttachmentList.new(
          payable:         @payable,
          parent_param:    @parent_param,
          attachment_name: @attachment_name,
          form_id:         @form_id
        )
        Input(
          id:       field_id,
          type:     :file,
          name:     "#{@parent_param}[#{@attachment_name}][]",
          multiple: true,
          required: true
        )
        FormFieldError { @payable.errors[@attachment_name].first }
      end

      div(data: { attachment_form_target: "progress" }, class: "hidden space-y-1") do
        Progress(value: 0, class: "bg-blue-500/20 [&>*]:bg-blue-500", data: { attachment_form_target: "bar" })
        div(class: "text-right text-xs text-muted-foreground", data: { attachment_form_target: "percent" }) { "0%" }
      end

      Button(type: :submit, variant: :primary, class: "w-full", data: { attachment_form_target: "submit" }) { "Save" }
    end
  end

  private

  def field_id = "#{@parent_param}_#{@attachment_name}"
end
