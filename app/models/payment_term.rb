# == Schema Information
#
# Table name: payment_terms
#
#  id               :bigint           not null, primary key
#  amount_type      :integer          default(0), not null
#  amount_value     :decimal(10, 2)   not null
#  anchor           :integer          default(0), not null
#  description      :string
#  due_date         :date
#  offset_direction :integer          default(0), not null
#  offset_unit      :integer          default(0), not null
#  offset_value     :integer          default(0), not null
#  payable_type     :string           not null
#  percentage       :integer
#  position         :integer          default(0), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  payable_id       :bigint           not null
#
# Indexes
#
#  index_payment_terms_on_payable               (payable_type,payable_id)
#  index_payment_terms_on_payable_and_position  (payable_type,payable_id,position)
#
class PaymentTerm < ApplicationRecord
  belongs_to :payable, polymorphic: true
  has_many :remittances, dependent: :destroy
  has_many :activities, as: :subject, dependent: :destroy

  delegate :time_zone, to: :payable, allow_nil: true
  delegate :currency,  to: :payable, allow_nil: true

  enum :amount_type,      { fixed: 0, percentage: 1 },                       prefix: true
  enum :offset_unit,      { days: 0, weeks: 1, months: 2 },                  prefix: true
  enum :offset_direction, { after: 0, before: 1 },                           prefix: true
  enum :anchor,           { booked_date: 0, event_date: 1 },                 prefix: true

  before_create :set_position_to_last

  validates :amount_value, presence: true, numericality: { greater_than: 0 }
  validates :percentage, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 100, only_integer: true }, if: :amount_type_percentage?
  validates :offset_value, presence: true, numericality: { greater_than_or_equal_to: 0, only_integer: true }

  def due_date
    self[:due_date] || computed_due_date
  end

  def computed_due_date
    return nil if payable.nil?

    anchor_date = payable.payment_terms_anchor_date(anchor.to_sym)
    return nil if anchor_date.blank?

    delta = offset_value.send(offset_unit)
    offset_direction_before? ? anchor_date - delta : anchor_date + delta
  end

  def due_date_overridden?
    self[:due_date].present?
  end

  def due_date_sort_key
    date = due_date&.to_date
    [ date ? 0 : 1, date || Date.new(0), position ]
  end

  def absolute_amount
    if amount_type_percentage?
      total = payable&.payment_terms_total
      return nil if total.blank? || percentage.blank?
      (percentage / 100.0) * total
    else
      amount_value
    end
  end

  def paid_amount
    remittances.sum(:amount)
  end

  def remaining_amount
    total = absolute_amount
    return nil if total.blank?
    total - paid_amount
  end

  def payment_status
    return :unpaid if remittances.none?
    total = absolute_amount
    return :paid if total.present? && total.positive? && paid_amount >= total
    :partial
  end

  private

  def set_position_to_last
    self.position = (payable.payment_terms.maximum(:position) || -1) + 1
  end
end
