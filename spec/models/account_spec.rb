require 'rails_helper'

RSpec.describe Account, type: :model do
  describe 'associations' do
    it { should have_many(:account_users).dependent(:destroy) }
    it { should have_many(:users).through(:account_users) }
    it { should have_many(:events).dependent(:destroy) }
    it { should have_many(:guests).through(:events) }
    it { should have_many(:guest_categories).through(:events) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:currency) }
    it { should validate_presence_of(:time_zone) }

    it 'rejects an unsupported currency code' do
      account = build(:account, currency: 'XYZ')
      expect(account).not_to be_valid
      expect(account.errors[:currency]).to be_present
    end

    it 'accepts a supported currency code' do
      expect(build(:account, currency: 'USD')).to be_valid
    end

    it 'rejects an unknown IANA timezone' do
      account = build(:account, time_zone: 'Mars/Olympus_Mons')
      expect(account).not_to be_valid
      expect(account.errors[:time_zone]).to be_present
    end

    it 'accepts a valid IANA timezone' do
      expect(build(:account, time_zone: 'America/Los_Angeles')).to be_valid
    end
  end

  describe 'attributes' do
    it 'defaults currency to PHP' do
      expect(Account.new.currency).to eq('PHP')
    end

    it 'defaults time_zone to Asia/Manila' do
      expect(Account.new.time_zone).to eq('Asia/Manila')
    end
  end

  describe '#in_zone' do
    it 'runs the block with Time.zone set to the account time_zone' do
      account = build(:account, time_zone: 'Asia/Tokyo')
      captured = account.in_zone { Time.zone.name }
      expect(captured).to eq('Asia/Tokyo')
    end
  end
end
