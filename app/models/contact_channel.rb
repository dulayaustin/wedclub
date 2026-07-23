# == Schema Information
#
# Table name: contact_channels
#
#  id                :bigint           not null, primary key
#  channel_type      :integer          not null
#  position          :integer
#  value             :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  contact_person_id :bigint           not null
#
# Indexes
#
#  index_contact_channels_on_contact_person_id  (contact_person_id)
#
# Foreign Keys
#
#  fk_rails_...  (contact_person_id => contact_people.id)
#
class ContactChannel < ApplicationRecord
  belongs_to :contact_person, inverse_of: :contact_channels

  enum :channel_type, {
    phone:     0,
    email:     1,
    whatsapp:  2,
    viber:     3,
    telegram:  4,
    messenger: 5,
    instagram: 6,
    facebook:  7,
    website:   8,
    other:     9
  }, prefix: true

  # Channel types whose value is a phone number (dial code + national number,
  # and can be linked via tel:).
  PHONE_CHANNELS = %w[phone whatsapp viber].freeze

  validates :channel_type, presence: true
  validates :value, presence: true

  def phone_channel?
    PHONE_CHANNELS.include?(channel_type.to_s)
  end
end
