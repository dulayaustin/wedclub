# == Schema Information
#
# Table name: event_venues
#
#  id           :bigint           not null, primary key
#  event_id     :bigint           not null
#  name         :string           not null
#  venue_type   :integer          not null
#  website      :string
#  role         :integer          not null
#  start_at     :datetime
#  end_at       :datetime
#  notes        :text
#  actual_cost  :decimal(10, 2)
#  status       :integer          default(0), not null
#  booked_at    :datetime
#  cancelled_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_event_venues_on_event_id           (event_id)
#  index_event_venues_on_event_id_and_role  (event_id,role) UNIQUE
#
# Foreign Keys
#
#  event_id (event_id => events.id)
#
class EventVenue < ApplicationRecord
  include Payable
  include Contactable
  include HasAddress

  belongs_to :event

  has_one_attached :contract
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
