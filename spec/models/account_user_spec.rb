require 'rails_helper'

RSpec.describe AccountUser, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should belong_to(:user) }
  end

  describe 'enums' do
    it { should define_enum_for(:role).with_values(coordinator: 0, bride: 1, groom: 2) }
    it { should define_enum_for(:access_level).with_values(full: 0, limited: 1).with_prefix.validating }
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

    it 'is true for a member with limited access' do
      expect(create(:account_user, account: account, access_level: :limited)).to be_limited_access
    end

    it 'is false for a member with full access' do
      expect(create(:account_user, account: account, access_level: :full)).not_to be_limited_access
    end

    it 'is false for the owner whatever the stored access level' do
      expect(create(:account_user, :owner, account: account, access_level: :limited)).not_to be_limited_access
    end

    it 'rejects an unknown access level' do
      membership = build(:account_user, account: account, access_level: 'admin')

      expect(membership).not_to be_valid
      expect(membership.errors[:access_level]).to be_present
    end
  end
end
