# == Schema Information
#
# Table name: event_members
#
#  id           :bigint           not null, primary key
#  access_level :integer          default("full"), not null
#  role         :integer          default("coordinator"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  event_id     :bigint           not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_event_members_on_event_id              (event_id)
#  index_event_members_on_event_id_and_user_id  (event_id,user_id) UNIQUE
#  index_event_members_on_user_id               (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#  fk_rails_...  (user_id => users.id)
#
class EventMember < ApplicationRecord
  belongs_to :event
  belongs_to :user

  enum :role, { coordinator: 0, bride: 1, groom: 2 }
  enum :access_level, { full: 0, limited: 1 }, prefix: true, validate: true

  validates :user_id, uniqueness: { scope: :event_id }
end
