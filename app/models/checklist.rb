# == Schema Information
#
# Table name: checklists
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  event_id   :bigint           not null
#
# Indexes
#
#  index_checklists_on_event_id               (event_id)
#  index_checklists_on_event_id_and_position  (event_id,position)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class Checklist < ApplicationRecord
  DEFAULT_CHECKLISTS = [
    "Things to bring on the wedding day",
    "Things to submit in church"
  ].freeze

  belongs_to :event
  has_many :checklist_groups, -> { order(:position) }, dependent: :destroy
  has_many :checklist_items, -> { order(:position) }, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :event_id }

  delegate :time_zone, to: :event, allow_nil: true
end
