# == Schema Information
#
# Table name: guests
#
#  id                :bigint           not null, primary key
#  age_group         :integer
#  attended_at       :datetime
#  first_name        :string           not null
#  guest_of          :integer
#  last_name         :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  event_id          :bigint           not null
#  guest_category_id :bigint
#
# Indexes
#
#  index_guests_on_event_id           (event_id)
#  index_guests_on_guest_category_id  (guest_category_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class Guest < ApplicationRecord
  belongs_to :event
  belongs_to :guest_category, optional: true

  delegate :time_zone, to: :event

  enum :age_group, { adult: 0, child: 1 }, prefix: true
  enum :guest_of, { bride: 0, groom: 1, both: 2 }, prefix: true

  validates :first_name, presence: true
  validates :last_name, presence: true

  scope :attended, -> { where.not(attended_at: nil) }
  scope :not_attended, -> { where(attended_at: nil) }

  def attended? = attended_at.present?

  # Virtual writer so the inline checkbox can submit guest[attended]=1/0.
  # Re-checking an already-attended guest keeps the original arrival time.
  def attended=(value)
    if ActiveModel::Type::Boolean.new.cast(value)
      self.attended_at ||= Time.current
    else
      self.attended_at = nil
    end
  end
end
