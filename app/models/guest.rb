# == Schema Information
#
# Table name: guests
#
#  id                :bigint           not null, primary key
#  age_group         :integer
#  first_name        :string           not null
#  guest_of          :integer
#  last_name         :string           not null
#  rsvp_at           :datetime
#  rsvp_status       :integer          default(0), not null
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
  # Provides rsvp_attending? / rsvp_declined? / rsvp_no_reply? plus matching scopes.
  enum :rsvp_status, { no_reply: 0, attending: 1, declined: 2 }, prefix: :rsvp

  validates :first_name, presence: true
  validates :last_name, presence: true

  before_save :stamp_rsvp_at, if: :rsvp_status_changed?

  def replied? = !rsvp_no_reply?

  private

  # rsvp_at tracks when the guest last gave an answer, so changing the answer
  # re-stamps it and going back to "no reply" clears it.
  def stamp_rsvp_at
    self.rsvp_at = replied? ? Time.current : nil
  end
end
