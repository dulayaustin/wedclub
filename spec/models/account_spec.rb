require 'rails_helper'

RSpec.describe Account, type: :model do
  describe 'associations' do
    it { should have_many(:account_users).dependent(:destroy) }
    it { should have_many(:users).through(:account_users) }
    it { should have_many(:events).dependent(:destroy) }
    it { should have_many(:guests).through(:events) }
    it { should have_many(:guest_categories).through(:events) }
    it { should have_many(:entourage_tags).through(:events) }
    it { should have_many(:supplier_categories).through(:events) }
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

  describe '#owner' do
    it 'returns the user flagged as owner' do
      account = create(:account)
      owner   = create(:user)
      create(:account_user, :owner, account: account, user: owner)
      create(:account_user, account: account, user: create(:user))

      expect(account.owner).to eq(owner)
    end

    it 'returns nil when there is no owner' do
      account = create(:account)
      create(:account_user, account: account, user: create(:user))

      expect(account.owner).to be_nil
    end
  end

  describe '#owned_by?' do
    it 'is true for the owner and false for other members' do
      account = create(:account)
      owner   = create(:user)
      member  = create(:user)
      create(:account_user, :owner, account: account, user: owner)
      create(:account_user, account: account, user: member)

      expect(account).to be_owned_by(owner)
      expect(account).not_to be_owned_by(member)
    end
  end

  describe '#in_zone' do
    it 'runs the block with Time.zone set to the account time_zone' do
      account = build(:account, time_zone: 'Asia/Tokyo')
      captured = account.in_zone { Time.zone.name }
      expect(captured).to eq('Asia/Tokyo')
    end
  end

  describe '#visible_events_for' do
    let(:owner)    { create(:user) }
    let(:employee) { create(:user) }

    context 'in a couple account' do
      let(:account) { create(:account) }
      let!(:event)  { create(:event, account: account) }

      it 'shows every event to any member' do
        account.account_users.create!(user: employee, role: :coordinator, access_level: :limited)

        expect(account.visible_events_for(employee)).to contain_exactly(event)
      end
    end

    context 'in a business account' do
      let(:account) { create(:account, :business) }
      let!(:assigned_event)   { create(:event, account: account) }
      let!(:unassigned_event) { create(:event, account: account) }

      before do
        account.account_users.create!(user: owner, role: :coordinator, owner: true)
        account.account_users.create!(user: employee, role: :coordinator)
        create(:event_member, event: assigned_event, user: employee)
      end

      it 'shows every event to the owner' do
        expect(account.visible_events_for(owner)).to contain_exactly(assigned_event, unassigned_event)
      end

      it 'shows an employee only the events they are assigned to' do
        expect(account.visible_events_for(employee)).to contain_exactly(assigned_event)
      end

      it 'ignores assignments in other accounts' do
        create(:event_member, user: employee)

        expect(account.visible_events_for(employee)).to contain_exactly(assigned_event)
      end
    end
  end
end
