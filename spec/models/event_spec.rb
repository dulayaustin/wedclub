require 'rails_helper'

RSpec.describe Event, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should have_many(:guests).dependent(:destroy) }
    it { should have_many(:guest_categories).dependent(:destroy) }
    it { should have_many(:supplier_categories).dependent(:destroy) }
    it { should have_many(:checklists).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:title) }
  end

  describe 'attributes' do
    it { should respond_to(:theme) }
  end

  describe '#currency' do
    it 'delegates to the account currency' do
      account = build(:account, currency: 'USD')
      event   = build(:event, account: account)
      expect(event.currency).to eq('USD')
    end
  end

  describe '#time_zone' do
    it 'delegates to the account time_zone' do
      account = build(:account, time_zone: 'America/Los_Angeles')
      event   = build(:event, account: account)
      expect(event.time_zone).to eq('America/Los_Angeles')
    end
  end

  describe '#in_zone' do
    it 'runs the block with Time.zone set to the account time_zone' do
      account = build(:account, time_zone: 'Asia/Tokyo')
      event   = build(:event, account: account)
      captured = event.in_zone { Time.zone.name }
      expect(captured).to eq('Asia/Tokyo')
    end
  end

  describe 'after_create' do
    let(:event) { create(:event) }
    it 'creates default guest categories' do
      expect(event.guest_categories.pluck(:name)).to match_array(GuestCategory::DEFAULT_CATEGORIES)
    end

    it 'creates default supplier categories' do
      expect(event.supplier_categories.pluck(:name)).to match_array(SupplierCategory::DEFAULT_CATEGORIES)
    end

    it 'creates default checklists' do
      expect(event.checklists.pluck(:name)).to match_array(Checklist::DEFAULT_CHECKLISTS)
    end
  end
end
