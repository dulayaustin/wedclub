require 'rails_helper'

RSpec.describe ChecklistGroup, type: :model do
  describe 'associations' do
    it { should belong_to(:checklist) }
    it { should have_many(:checklist_items).dependent(:nullify) }
  end

  describe 'validations' do
    subject { build(:checklist_group) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:checklist_id) }
  end

  describe 'position' do
    it 'appends new groups to the end of their checklist' do
      checklist = create(:checklist)
      first  = create(:checklist_group, checklist: checklist)
      second = create(:checklist_group, checklist: checklist)
      expect([ first.position, second.position ]).to eq([ 0, 1 ])
    end
  end
end
