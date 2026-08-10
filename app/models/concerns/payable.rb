module Payable
  extend ActiveSupport::Concern

  MAX_ATTACHMENTS = 5

  included do
    has_many :payment_terms,
             -> { order(:position) },
             as: :payable,
             dependent: :destroy

    has_many :remittances, as: :payable, dependent: :destroy
  end

  def time_zone
    event&.time_zone
  end

  def persisted_attachments(attachment_name)
    public_send(attachment_name).attachments.select do |attachment|
      attachment.persisted? && attachment.blob&.persisted?
    end
  end

  def remaining_attachment_slots(attachment_name)
    MAX_ATTACHMENTS - persisted_attachments(attachment_name).size
  end

  def attachment_limit_reached?(attachment_name)
    remaining_attachment_slots(attachment_name) <= 0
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
    remittances.sum(:amount)
  end

  def remaining_amount
    total = payment_terms_total
    return nil if total.blank?
    total - paid_amount
  end

  def payment_status
    return :unpaid if remittances.none?
    total = payment_terms_total
    return :paid if total.present? && total.positive? && paid_amount >= total
    :partial
  end
end
