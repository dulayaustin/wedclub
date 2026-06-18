# frozen_string_literal: true

class Views::Shared::PaymentTermsSection < Views::Base
  def initialize(payable:, parent_param:, available_anchors: Views::Shared::PaymentTermsFields::ANCHORS)
    @payable           = payable
    @parent_param      = parent_param
    @available_anchors = available_anchors
  end

  def view_template
    div(
      class: "space-y-2",
      data:  {
        controller: "nested-form payment-terms-remaining",
        action:     "input->payment-terms-remaining#recompute click->payment-terms-remaining#scheduleRecompute",
        payment_terms_remaining_currency_value: @payable.currency
      }
    ) do
      Accordion do
        AccordionItem(open: expanded?, class: "border rounded-lg") do
          AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
            div(class: "flex items-center gap-3") do
              span(class: "text-sm font-medium") { "Payment Terms" }
              remaining = initial_remaining
              span(
                class: "text-xs #{remaining_color_class(remaining)}",
                data:  { payment_terms_remaining_target: "container" }
              ) do
                plain "Remaining: "
                span(data: { payment_terms_remaining_target: "value" }) { format_currency(remaining, currency: @payable.currency) }
              end
            end
            AccordionIcon()
          end

          AccordionContent do
            div(class: "space-y-2 px-4 pb-4") do
              div(class: "flex justify-end") do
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
                    payable:           @payable,
                    available_anchors: @available_anchors
                  )
                end
              end

              template(data: { nested_form_target: "template" }) do
                render Views::Shared::PaymentTermsFields.new(
                  payment_term:      PaymentTerm.new,
                  index:             "__INDEX__",
                  parent_param:      @parent_param,
                  payable:           @payable,
                  available_anchors: @available_anchors
                )
              end
            end
          end
        end
      end
    end
  end

  private

  def expanded?
    @payable.payment_terms.reject(&:marked_for_destruction?).any?
  end

  def percentage_overflow_warning
    pct_total = @payable.payment_terms
                        .select { |t| t.amount_type.to_s == "percentage" && t.percentage.present? }
                        .sum { |t| t.percentage.to_i }
    return nil if pct_total.zero? || pct_total == 100
    "Percentage payment terms add up to #{pct_total}%, not 100%."
  end

  def initial_remaining
    allocated = @payable.payment_terms
                        .reject(&:marked_for_destruction?)
                        .sum { |t| t.absolute_amount.to_f }
    @payable.actual_cost.to_f - allocated
  end

  def remaining_color_class(value)
    if value.negative?
      "text-red-600"
    elsif value.positive?
      "text-green-600"
    else
      "text-muted-foreground"
    end
  end
end
