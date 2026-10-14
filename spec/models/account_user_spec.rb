require 'rails_helper'

RSpec.describe AccountUser, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should belong_to(:user) }
  end

  describe 'enums' do
    it { should define_enum_for(:role).with_values(coordinator: 0, bride: 1, groom: 2) }
  end

  describe 'ownership' do
    it 'allows only one owner per account' do
      account = create(:account)
      create(:account_user, :owner, account: account, user: create(:user))
      duplicate = build(:account_user, :owner, account: account, user: create(:user))

      expect { duplicate.save!(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it 'allows the same user to own different accounts' do
      user = create(:user)
      create(:account_user, :owner, account: create(:account), user: user)

      expect {
        create(:account_user, :owner, account: create(:account), user: user)
      }.not_to raise_error
    end

    it 'allows multiple non-owner members on one account' do
      account = create(:account)
      create(:account_user, account: account, user: create(:user))

      expect {
        create(:account_user, account: account, user: create(:user))
      }.not_to raise_error
    end
  end

  describe '#limited_access?' do
    let(:account) { create(:account) }

    def add_member(role:, owner: false)
      create(:account_user, account: account, user: create(:user), role: role, owner: owner)
    end

    %w[bride groom].each do |owner_role|
      it "limits a coordinator invited to a #{owner_role}-owned account" do
        add_member(role: owner_role, owner: true)

        expect(add_member(role: :coordinator)).to be_limited_access
      end
    end

    it 'does not limit the couple' do
      add_member(role: :bride, owner: true)

      expect(add_member(role: :groom)).not_to be_limited_access
    end

    it 'does not limit a coordinator who owns the account' do
      expect(add_member(role: :coordinator, owner: true)).not_to be_limited_access
    end

    it 'does not limit a coordinator in a coordinator-owned account' do
      add_member(role: :coordinator, owner: true)

      expect(add_member(role: :coordinator)).not_to be_limited_access
    end

    it 'lifts the limit once the coordinator takes ownership' do
      bride = add_member(role: :bride, owner: true)
      coordinator = add_member(role: :coordinator)

      bride.update!(owner: false)
      coordinator.update!(owner: true)

      expect(coordinator.reload).not_to be_limited_access
    end
  end
end
