# frozen_string_literal: true

class Views::Shared::AttachmentForm < Views::Base
  def initialize(payable:, parent_param:, attachment_name:, form_url:, form_id:)
    @payable         = payable
    @parent_param    = parent_param
    @attachment_name = attachment_name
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

      render Views::Shared::AttachmentFields.new(
        payable:         @payable,
        parent_param:    @parent_param,
        attachment_name: @attachment_name,
        form_id:         @form_id
      )
    end
  end
end
