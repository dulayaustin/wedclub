# == Schema Information
#
# Table name: checklist_items
#
#  id                 :bigint           not null, primary key
#  assigned_to        :string
#  content            :text             not null
#  done               :boolean          default(FALSE), not null
#  due_date           :date
#  notes              :text
#  position           :integer          default(0), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  checklist_group_id :bigint
#  checklist_id       :bigint           not null
#
# Indexes
#
#  index_checklist_items_on_checklist_group_id         (checklist_group_id)
#  index_checklist_items_on_checklist_id               (checklist_id)
#  index_checklist_items_on_checklist_id_and_position  (checklist_id,position)
#
# Foreign Keys
#
#  fk_rails_...  (checklist_group_id => checklist_groups.id)
#  fk_rails_...  (checklist_id => checklists.id)
#
class ChecklistItem < ApplicationRecord
  belongs_to :checklist
  belongs_to :checklist_group, optional: true

  before_create :set_position_to_last

  validates :content, presence: true

  delegate :time_zone, to: :checklist, allow_nil: true

  private

  def set_position_to_last
    self.position = (checklist.checklist_items.maximum(:position) || -1) + 1
  end
end
