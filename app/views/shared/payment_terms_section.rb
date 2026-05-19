# frozen_string_literal: true

class Views::Shared::PaymentTermsSection < Views::Base
  def initialize(payable:, parent_param:, available_anchors: Views::Shared::PaymentTermsFields::ANCHORS)
    @payable           = payable
    @parent_param      = parent_param
    @available_anchors = available_anchors
  end

  def view_template
    div(class: "space-y-2", data: { controller: "nested-form" }) do
      div(class: "flex items-center justify-between") do
        p(class: "text-sm font-medium") { "Payment Terms" }
        Button(
          type:    :button,
          variant: :outline,
          size:    :sm,
          data:    { action: "click->nested-form#add" }
        ) { "Add Payment Term" }
      end

      if percentage_overflow_warning
        p(class: "text-xs text-amber-600") { percentage_overflow_warning }
      end

      div(class: "space-y-2", data: { nested_form_target: "rows" }) do
        @payable.payment_terms.each_with_index do |term, idx|
          render Views::Shared::PaymentTermsFields.new(
            payment_term:      term,
            index:             idx,
            parent_param:      @parent_param,
            available_anchors: @available_anchors
          )
        end
      end

      template(data: { nested_form_target: "template" }) do
        render Views::Shared::PaymentTermsFields.new(
          payment_term:      PaymentTerm.new,
          index:             "__INDEX__",
          parent_param:      @parent_param,
          available_anchors: @available_anchors
        )
      end
    end
  end

  private

  def percentage_overflow_warning
    pct_total = @payable.payment_terms
                        .select { |t| t.amount_type.to_s == "percentage" && t.amount_value.present? }
                        .sum { |t| t.amount_value.to_d }
    return nil if pct_total.zero? || pct_total == 100
    "Percentage payment terms add up to #{pct_total}%, not 100%."
  end
end
