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

    it 'rejects an unsupported currency code' do
      account = build(:account, currency: 'XYZ')
      expect(account).not_to be_valid
      expect(account.errors[:currency]).to be_present
    end

    it 'accepts a supported currency code' do
      expect(build(:account, currency: 'USD')).to be_valid
    end
  end

  describe 'attributes' do
    it 'defaults currency to PHP' do
      expect(Account.new.currency).to eq('PHP')
    end
  end
end
