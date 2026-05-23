require 'rails_helper'

RSpec.describe Event, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should have_many(:guests).dependent(:destroy) }
    it { should have_many(:guest_categories).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:title) }
    it { should validate_presence_of(:time_zone) }

    it 'rejects an unknown IANA timezone' do
      event = build(:event, time_zone: 'Mars/Olympus_Mons')
      expect(event).not_to be_valid
      expect(event.errors[:time_zone]).to be_present
    end

    it 'accepts a valid IANA timezone' do
      expect(build(:event, time_zone: 'America/Los_Angeles')).to be_valid
    end
  end

  describe 'attributes' do
    it { should respond_to(:theme) }

    it 'defaults time_zone to Asia/Manila' do
      expect(Event.new.time_zone).to eq('Asia/Manila')
    end
  end

  describe '#currency' do
    it 'delegates to the account currency' do
      account = build(:account, currency: 'USD')
      event   = build(:event, account: account)
      expect(event.currency).to eq('USD')
    end
  end

  describe '#in_zone' do
    it 'runs the block with Time.zone set to the event time_zone' do
      event = build(:event, time_zone: 'Asia/Tokyo')
      captured = event.in_zone { Time.zone.name }
      expect(captured).to eq('Asia/Tokyo')
    end
  end

  describe 'after_create' do
    let(:event) { create(:event) }
    it 'creates default guest categories' do
      expect(event.guest_categories.pluck(:name)).to match_array(GuestCategory::DEFAULT_CATEGORIES)
    end
  end
end
