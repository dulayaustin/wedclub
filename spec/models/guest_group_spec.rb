require 'rails_helper'

RSpec.describe GuestGroup, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should belong_to(:leader).class_name('Guest').optional }
    it { should have_many(:guests).dependent(:nullify) }
  end

  describe 'validations' do
    subject { build(:guest_group) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:event_id) }
  end

  describe 'leader' do
    let(:guest_group) { create(:guest_group) }

    it 'accepts a member of the group' do
      member = create(:guest, event: guest_group.event, guest_group: guest_group)

      expect(guest_group.update(leader: member)).to be(true)
    end

    it 'rejects a guest outside the group' do
      outsider = create(:guest, event: guest_group.event)

      expect(guest_group.update(leader: outsider)).to be(false)
      expect(guest_group.errors[:leader]).to include('must be a member of the group')
    end

    it 'is cleared when the leader moves to another group' do
      member = create(:guest, event: guest_group.event, guest_group: guest_group)
      guest_group.update!(leader: member)

      member.update!(guest_group: create(:guest_group, event: guest_group.event))

      expect(guest_group.reload.leader).to be_nil
    end

    it 'marks only the leader as group leader' do
      member = create(:guest, event: guest_group.event, guest_group: guest_group)
      other_member = create(:guest, event: guest_group.event, guest_group: guest_group)
      guest_group.update!(leader: member)

      expect(member.reload).to be_group_leader
      expect(other_member.reload).not_to be_group_leader
    end

    it 'is cleared when the leader is deleted' do
      member = create(:guest, event: guest_group.event, guest_group: guest_group)
      guest_group.update!(leader: member)

      member.destroy

      expect(guest_group.reload.leader).to be_nil
    end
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
