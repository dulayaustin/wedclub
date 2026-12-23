# == Schema Information
#
# Table name: guest_groups
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  event_id   :bigint           not null
#  leader_id  :bigint
#
# Indexes
#
#  index_guest_groups_on_event_id           (event_id)
#  index_guest_groups_on_event_id_and_name  (event_id,name) UNIQUE
#  index_guest_groups_on_leader_id          (leader_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#  fk_rails_...  (leader_id => guests.id) ON DELETE => nullify
#
class GuestGroup < ApplicationRecord
  belongs_to :event
  belongs_to :leader, class_name: "Guest", optional: true
  has_many :guests, dependent: :nullify

  validates :name, presence: true, uniqueness: { scope: :event_id }
  validate :leader_must_be_member

  def self.search_by_name(query)
    where(arel_table[:name].matches("%#{sanitize_sql_like(query.to_s.squish)}%"))
  end

  def members = guests.invited

  private

  def leader_must_be_member
    return if leader.nil?
    return if leader.guest_group_id == id && leader.plus_one_of_id.nil?

    errors.add(:leader, "must be a member of the group")
  end
end
