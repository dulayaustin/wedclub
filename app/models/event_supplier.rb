# == Schema Information
#
# Table name: event_suppliers
#
#  id                   :bigint           not null, primary key
#  event_id             :bigint           not null
#  supplier_category_id :bigint
#  name                 :string           not null
#  actual_cost          :decimal(10, 2)
#  status               :integer          default(0), not null
#  booked_at            :datetime
#  cancelled_at         :datetime
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
# Indexes
#
#  index_event_suppliers_on_event_id              (event_id)
#  index_event_suppliers_on_supplier_category_id  (supplier_category_id)
#  index_event_suppliers_on_event_id_and_name     (event_id, name) UNIQUE
#
# Foreign Keys
#
#  event_id             (event_id => events.id)
#  supplier_category_id (supplier_category_id => supplier_categories.id)
#
class EventSupplier < ApplicationRecord
  include Payable

  belongs_to :event
  belongs_to :supplier_category, optional: true

  has_one_attached :contract
  has_many_attached :packages

  enum :status, { prospective: 0, booked: 1, cancelled: 2 }, prefix: true

  validates :name, presence: true, uniqueness: { scope: :event_id, case_sensitive: false }
  validates :actual_cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  before_save :set_status_timestamps

  def payment_terms_anchor_date(anchor)
    case anchor
    when :event_date  then event&.event_date
    when :booked_date then booked_at
    end
  end

  private

  def set_status_timestamps
    return unless status_changed?
    self.booked_at    = Time.current if status_booked?
    self.cancelled_at = Time.current if status_cancelled?
  end
end
