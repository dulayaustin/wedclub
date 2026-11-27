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
    it { should respond_to(:hashtag) }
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

  describe '#notifiable_users' do
    let(:owner)            { create(:user) }
    let(:assigned_staff)   { create(:user) }
    let(:unassigned_staff) { create(:user) }
    let(:limited_staff)    { create(:user) }

    def add_members(account)
      account.account_users.create!(user: owner, role: :coordinator, owner: true)
      account.account_users.create!(user: assigned_staff, role: :coordinator, access_level: :full)
      account.account_users.create!(user: unassigned_staff, role: :coordinator, access_level: :full)
      account.account_users.create!(user: limited_staff, role: :coordinator, access_level: :limited)
    end

    it 'notifies every full-access member of a couple account' do
      account = create(:account).tap { |record| add_members(record) }
      event = create(:event, account: account)

      expect(event.notifiable_users).to contain_exactly(owner, assigned_staff, unassigned_staff)
    end

    it 'notifies the owner and assigned full-access staff of a business account' do
      account = create(:account, :business).tap { |record| add_members(record) }
      event = create(:event, account: account)
      create(:event_member, event: event, user: assigned_staff)
      create(:event_member, event: event, user: limited_staff)

      expect(event.notifiable_users).to contain_exactly(owner, assigned_staff)
    end
  end
end
