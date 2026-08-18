# == Schema Information
#
# Table name: event_suppliers
#
#  id                   :bigint           not null, primary key
#  actual_cost          :decimal(10, 2)
#  booked_at            :datetime
#  cancelled_at         :datetime
#  name                 :string           not null
#  notes                :text
#  status               :integer          default(0), not null
#  website              :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  event_id             :bigint           not null
#  supplier_category_id :bigint
#
# Indexes
#
#  index_event_suppliers_on_event_id              (event_id)
#  index_event_suppliers_on_event_id_and_name     (event_id,name) UNIQUE
#  index_event_suppliers_on_supplier_category_id  (supplier_category_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#  fk_rails_...  (supplier_category_id => supplier_categories.id)
#
class EventSupplier < ApplicationRecord
  include Payable
  include Contactable

  belongs_to :event, inverse_of: :event_suppliers
  belongs_to :supplier_category, optional: true

  has_many_attached :contracts
  has_many_attached :packages

  enum :status, { prospective: 0, booked: 1, cancelled: 2 }, prefix: true

  validates :name, presence: true, uniqueness: { scope: :event_id, case_sensitive: false }
  validates :actual_cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :actual_cost, presence: true, unless: :new_record?
  validates :booked_at, presence: true, if: :status_booked?

  before_validation :set_status_timestamps

  def payable_kind = "supplier"

  private

  def set_status_timestamps
    return unless status_changed?
    self.booked_at    = Time.current if status_booked?    && booked_at.blank?
    self.cancelled_at = Time.current if status_cancelled? && cancelled_at.blank?
  end
end
