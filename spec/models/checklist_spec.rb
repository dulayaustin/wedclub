require 'rails_helper'

RSpec.describe Checklist, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should have_many(:checklist_groups).dependent(:destroy) }
    it { should have_many(:checklist_items).dependent(:destroy) }
  end

  describe 'validations' do
    subject { build(:checklist) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:event_id) }
  end

  describe '#time_zone' do
    it 'delegates to the event' do
      checklist = build(:checklist)
      expect(checklist.time_zone).to eq(checklist.event.time_zone)
    end
  end
end
