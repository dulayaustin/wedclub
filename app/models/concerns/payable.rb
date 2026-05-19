module Payable
  extend ActiveSupport::Concern

  included do
    has_many :payment_terms,
             -> { order(:position) },
             as: :payable,
             dependent: :destroy

    accepts_nested_attributes_for :payment_terms,
                                  allow_destroy: true,
                                  reject_if:     :all_blank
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
end
