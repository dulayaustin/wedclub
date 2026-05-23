module Payable
  extend ActiveSupport::Concern

  included do
    has_many :payment_terms,
             -> { order(:position) },
             as: :payable,
             dependent: :destroy

    has_many :payments, as: :payable, dependent: :destroy

    accepts_nested_attributes_for :payment_terms,
                                  allow_destroy: true,
                                  reject_if:     :all_blank
  end

  def time_zone
    event&.time_zone
  end

  def currency
    event&.currency
  end

  def payment_terms_total
    actual_cost || 0
  end

  def payment_terms_anchor_date(anchor)
    case anchor
    when :event_date  then event&.event_date
    when :booked_date then respond_to?(:booked_at) ? booked_at : created_at
    end
  end

  def paid_amount
    payments.sum(:amount)
  end

  def remaining_amount
    total = payment_terms_total
    return nil if total.blank?
    total - paid_amount
  end

  def payment_status
    return :unpaid if payments.none?
    total = payment_terms_total
    return :paid if total.present? && total.positive? && paid_amount >= total
    :partial
  end
end
