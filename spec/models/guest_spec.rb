require 'rails_helper'

RSpec.describe Guest, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should belong_to(:guest_category).optional }
  end

  describe 'enums' do
    it { should define_enum_for(:age_group).with_values({ adult: 0, child: 1 }).with_prefix }
    it { should define_enum_for(:guest_of).with_values({ bride: 0, groom: 1, both: 2 }).with_prefix }
  end

  describe 'validations' do
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
  end

  describe 'attendance' do
    describe '#attended?' do
      it 'is true when attended_at is set' do
        expect(build(:guest, :attended).attended?).to be(true)
      end

      it 'is false when attended_at is nil' do
        expect(build(:guest).attended?).to be(false)
      end
    end

    describe '#attended=' do
      it 'stamps the arrival time when checked' do
        guest = build(:guest)
        guest.attended = "1"
        expect(guest.attended_at).to be_present
      end

      it 'keeps the original arrival time when re-checked' do
        original = 2.hours.ago
        guest = build(:guest, attended_at: original)
        guest.attended = "1"
        expect(guest.attended_at).to be_within(1.second).of(original)
      end

      it 'clears the arrival time when unchecked' do
        guest = build(:guest, :attended)
        guest.attended = "0"
        expect(guest.attended_at).to be_nil
      end
    end

    describe 'scopes' do
      let(:event) { create(:event) }
      let!(:attended_guest) { create(:guest, :attended, event: event) }
      let!(:pending_guest) { create(:guest, event: event) }

      it 'returns only checked-in guests' do
        expect(event.guests.attended).to contain_exactly(attended_guest)
      end

      it 'returns only guests who have not checked in' do
        expect(event.guests.not_attended).to contain_exactly(pending_guest)
      end
    end
  end

  describe 'delegations' do
    it 'delegates time_zone to the event' do
      guest = build(:guest)
      expect(guest.time_zone).to eq(guest.event.time_zone)
    end
  end
end
