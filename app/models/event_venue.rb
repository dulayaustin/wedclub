# == Schema Information
#
# Table name: event_venues
#
#  id           :bigint           not null, primary key
#  actual_cost  :decimal(10, 2)
#  booked_at    :datetime
#  cancelled_at :datetime
#  end_at       :datetime
#  name         :string           not null
#  notes        :text
#  role         :integer          not null
#  start_at     :datetime
#  status       :integer          default(0), not null
#  venue_type   :integer          not null
#  website      :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  event_id     :bigint           not null
#
# Indexes
#
#  index_event_venues_on_event_id           (event_id)
#  index_event_venues_on_event_id_and_role  (event_id,role) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class EventVenue < ApplicationRecord
  include Payable
  include Contactable
  include HasAddress

  belongs_to :event

  has_many_attached :contracts
  has_many_attached :packages

  enum :venue_type, { church: 0, garden: 1, beach: 2, hall: 3, hotel: 4 }, prefix: true
  enum :role, { ceremony: 0, reception: 1 }, prefix: true
  enum :status, { prospective: 0, booked: 1, cancelled: 2 }, prefix: true

  validates :role, presence: true, uniqueness: { scope: :event_id }
  validates :name, presence: true
  validates :venue_type, presence: true
  validates :actual_cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :actual_cost, presence: true, unless: :new_record?
  validates :booked_at, presence: true, if: :status_booked?
  validate :end_at_after_start_at, if: -> { start_at.present? && end_at.present? }

  before_validation :set_status_timestamps

  def payable_kind = "venue"

  private

  def end_at_after_start_at
    errors.add(:end_at, "must be after start time") if end_at <= start_at
  end

  def set_status_timestamps
    return unless status_changed?
    self.booked_at    = Time.current if status_booked?    && booked_at.blank?
    self.cancelled_at = Time.current if status_cancelled? && cancelled_at.blank?
  end
end
