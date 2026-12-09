require 'rails_helper'

RSpec.describe GuestGroup, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should have_many(:guests).dependent(:nullify) }
  end

  describe 'validations' do
    subject { build(:guest_group) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:event_id) }
  end

  describe '#destroy' do
    it 'keeps its guests and takes them out of the group' do
      guest_group = create(:guest_group)
      guest = create(:guest, event: guest_group.event, guest_group: guest_group)

      guest_group.destroy

      expect(guest.reload.guest_group).to be_nil
    end
  end
end
