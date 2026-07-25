# == Schema Information
#
# Table name: checklist_groups
#
#  id           :bigint           not null, primary key
#  name         :string           not null
#  position     :integer          default(0), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  checklist_id :bigint           not null
#
# Indexes
#
#  index_checklist_groups_on_checklist_id               (checklist_id)
#  index_checklist_groups_on_checklist_id_and_position  (checklist_id,position)
#
# Foreign Keys
#
#  fk_rails_...  (checklist_id => checklists.id)
#
class ChecklistGroup < ApplicationRecord
  belongs_to :checklist
  has_many :checklist_items, -> { order(:position) }, dependent: :nullify

  before_create :set_position_to_last

  validates :name, presence: true, uniqueness: { scope: :checklist_id }

  private

  def set_position_to_last
    self.position = (checklist.checklist_groups.maximum(:position) || -1) + 1
  end
end
