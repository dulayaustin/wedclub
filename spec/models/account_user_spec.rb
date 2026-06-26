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
end
