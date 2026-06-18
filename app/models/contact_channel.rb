# == Schema Information
#
# Table name: contact_channels
#
#  id                :bigint           not null, primary key
#  contact_person_id :bigint           not null
#  channel_type      :integer          not null
#  value             :string           not null
#  position          :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_contact_channels_on_contact_person_id  (contact_person_id)
#
# Foreign Keys
#
#  contact_person_id  (contact_person_id => contact_people.id)
#
class ContactChannel < ApplicationRecord
  belongs_to :contact_person, inverse_of: :contact_channels

  enum :channel_type, {
    phone:     0,
    mobile:    1,
    email:     2,
    whatsapp:  3,
    viber:     4,
    telegram:  5,
    messenger: 6,
    instagram: 7,
    facebook:  8,
    website:   9,
    other:     10
  }, prefix: true

  validates :channel_type, presence: true
  validates :value, presence: true
end
