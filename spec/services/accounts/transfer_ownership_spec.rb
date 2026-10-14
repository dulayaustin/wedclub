require 'rails_helper'

RSpec.describe Accounts::TransferOwnership do
  let(:account) { create(:account) }
  let(:owner)   { create(:user) }
  let(:member)  { create(:user) }

  let!(:owner_membership)  { create(:account_user, :owner, account: account, user: owner) }
  let!(:member_membership) { create(:account_user, account: account, user: member) }

  describe '#call' do
    context 'when transferring to another member' do
      subject(:result) { described_class.new(account: account, new_owner: member).call }

      it 'returns a successful result' do
        expect(result).to be_success
      end

      it 'makes the new member the owner' do
        result
        expect(member_membership.reload).to be_owner
      end

      it 'gives the new owner full access' do
        member_membership.update!(access_level: :limited)
        result
        expect(member_membership.reload).to be_access_level_full
      end

      it 'demotes the previous owner' do
        result
        expect(owner_membership.reload).not_to be_owner
      end

      it 'leaves exactly one owner' do
        result
        expect(account.account_users.where(owner: true).count).to eq(1)
        expect(account.owner).to eq(member)
      end
    end

    context 'when the user is not a member' do
      let(:stranger) { create(:user) }

      subject(:result) { described_class.new(account: account, new_owner: stranger).call }

      it 'fails without changing ownership' do
        expect(result).not_to be_success
        expect(result.error).to be_present
        expect(account.owner).to eq(owner)
      end
    end

    context 'when the user is already the owner' do
      subject(:result) { described_class.new(account: account, new_owner: owner).call }

      it 'fails and keeps the existing owner' do
        expect(result).not_to be_success
        expect(result.error).to be_present
        expect(account.owner).to eq(owner)
      end
    end
  end
end
