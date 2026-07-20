# == Schema Information
#
# Table name: remittances
#
#  id              :bigint           not null, primary key
#  amount          :decimal(10, 2)   not null
#  notes           :text
#  paid_at         :date             not null
#  paid_by         :string
#  payable_type    :string           not null
#  payment_method  :integer
#  reference       :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  payable_id      :bigint           not null
#  payment_term_id :bigint
#
# Indexes
#
#  index_remittances_on_payable              (payable_type,payable_id)
#  index_remittances_on_payable_and_paid_at  (payable_type,payable_id,paid_at)
#  index_remittances_on_payment_term_id      (payment_term_id)
#
# Foreign Keys
#
#  fk_rails_...  (payment_term_id => payment_terms.id)
#
class Remittance < ApplicationRecord
  ALLOWED_RECEIPT_CONTENT_TYPES = %w[
    image/jpeg image/png image/gif image/webp image/heic application/pdf
  ].freeze

  PAYMENT_METHOD_LABELS = {
    "cash"          => "Cash",
    "check"         => "Check",
    "credit_card"   => "Credit Card",
    "bank_transfer" => "Bank Transfer",
    "e_wallet"      => "E-Wallet",
    "other"         => "Other"
  }.freeze

  belongs_to :payable, polymorphic: true
  belongs_to :payment_term, optional: true
  has_one_attached :receipt

  delegate :time_zone, to: :payable, allow_nil: true
  delegate :currency,  to: :payable, allow_nil: true

  enum :payment_method, {
    cash:          0,
    check:         1,
    credit_card:   2,
    bank_transfer: 3,
    e_wallet:      4,
    other:         5
  }, prefix: true

  validates :amount,         presence: true, numericality: { greater_than: 0 }
  validates :paid_at,        presence: true
  validates :payment_method, presence: true
  validate  :payment_term_matches_payable
  validate  :receipt_content_type, if: -> { receipt.attached? }

  before_validation :sync_payable_from_term, if: -> { payment_term && payable.nil? }

  private

  def sync_payable_from_term
    self.payable = payment_term.payable
  end

  def payment_term_matches_payable
    return if payment_term.nil?
    return if payment_term.payable_type == payable_type && payment_term.payable_id == payable_id
    errors.add(:payment_term, "must belong to the same payable")
  end

  def receipt_content_type
    return if ALLOWED_RECEIPT_CONTENT_TYPES.include?(receipt.content_type)
    errors.add(:receipt, "must be an image or PDF")
  end
end
