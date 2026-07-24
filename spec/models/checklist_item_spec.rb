require 'rails_helper'

RSpec.describe ChecklistItem, type: :model do
  describe 'associations' do
    it { should belong_to(:checklist) }
    it { should belong_to(:checklist_group).optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:content) }
  end

  describe '#time_zone' do
    it 'delegates through the checklist to the event' do
      item = build(:checklist_item)
      expect(item.time_zone).to eq(item.checklist.time_zone)
    end
  end

  describe 'position' do
    it 'appends new items to the end of their checklist' do
      checklist = create(:checklist)
      first  = create(:checklist_item, checklist: checklist)
      second = create(:checklist_item, checklist: checklist)
      expect([ first.position, second.position ]).to eq([ 0, 1 ])
    end
  end
end
