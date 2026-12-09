# == Schema Information
#
# Table name: guest_groups
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  event_id   :bigint           not null
#
# Indexes
#
#  index_guest_groups_on_event_id           (event_id)
#  index_guest_groups_on_event_id_and_name  (event_id,name) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class GuestGroup < ApplicationRecord
  belongs_to :event
  has_many :guests, dependent: :nullify

  validates :name, presence: true, uniqueness: { scope: :event_id }
end
