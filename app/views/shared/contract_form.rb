# frozen_string_literal: true

class Views::Shared::ContractForm < Views::Base
  def self.dom_id(payable) = "event-#{payable.payable_kind}-contract-form-#{payable.id}"

  def self.frame_id(payable) = "#{dom_id(payable)}-frame"

  def initialize(payable:, parent_param:, form_url:, form_id:)
    @payable      = payable
    @parent_param = parent_param
    @form_url     = form_url
    @form_id      = form_id
  end

  def view_template
    div(class: "space-y-6") do
      render Views::Shared::PayableSummary.new(payable: @payable)

      render Views::Shared::AttachmentForm.new(
        payable:         @payable,
        parent_param:    @parent_param,
        attachment_name: :contracts,
        form_url:        @form_url,
        form_id:         @form_id
      )

      render Views::Shared::PaymentTermsList.new(payable: @payable)
    end
  end
end
