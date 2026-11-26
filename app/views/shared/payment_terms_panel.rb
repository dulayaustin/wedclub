# frozen_string_literal: true

class Views::Shared::PaymentTermsPanel < Views::Base
  def initialize(payable:)
    @payable = payable
  end

  def view_template
    div(class: "space-y-6") do
      render Views::Shared::PayableSummary.new(payable: @payable)
      render Views::Shared::PaymentTermsList.new(payable: @payable)
    end
  end
end
