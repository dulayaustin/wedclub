# frozen_string_literal: true

class Views::Shared::PackagesForm < Views::Base
  def self.dom_id(payable) = "event-#{payable.payable_kind}-packages-form-#{payable.id}"

  def initialize(payable:, parent_param:, form_url:, form_id:)
    @payable      = payable
    @parent_param = parent_param
    @form_url     = form_url
    @form_id      = form_id
  end

  def view_template
    div(class: "space-y-6") do
      div(class: "space-y-2") do
        p(class: "text-base font-semibold") { @payable.name }
      end

      render Views::Shared::AttachmentForm.new(
        payable:         @payable,
        parent_param:    @parent_param,
        attachment_name: :packages,
        label:           "",
        saved_message:   "Packages saved",
        form_url:        @form_url,
        form_id:         @form_id
      )
    end
  end
end
