require 'rails_helper'

RSpec.describe Accounts::AcceptCollaboratorInvite do
  let(:account) { create(:account) }
  let(:invitee) { create(:user) }

  describe '#call' do
    it 'adds the user with the invite role and marks it accepted' do
      invite = create(:account_collaborator_invite, account: account, role: :groom, email: invitee.email)

      result = described_class.new(invite: invite, user: invitee).call

      expect(result).to be_success
      membership = account.account_users.find_by(user: invitee)
      expect(membership.role).to eq('groom')
      expect(invite.reload).to be_accepted
      expect(invite.accepted_by).to eq(invitee)
    end

    it 'carries the invite access level onto the membership' do
      invite = create(:account_collaborator_invite, account: account, access_level: :limited, email: invitee.email)

      described_class.new(invite: invite, user: invitee).call

      expect(account.account_users.find_by(user: invitee)).to be_limited_access
    end

    it 'is idempotent when the user is already a member' do
      invite = create(:account_collaborator_invite, account: account, email: invitee.email)
      create(:account_user, account: account, user: invitee)

      expect do
        result = described_class.new(invite: invite, user: invitee).call
        expect(result).to be_success
      end.not_to change(account.account_users, :count)
    end

    it 'fails for an expired invite' do
      invite = create(:account_collaborator_invite, :expired, account: account, email: invitee.email)

      result = described_class.new(invite: invite, user: invitee).call

      expect(result).not_to be_success
      expect(account.account_users.exists?(user: invitee)).to be(false)
    end

    it 'fails for an already-accepted invite' do
      invite = create(:account_collaborator_invite, :accepted, account: account, email: invitee.email)

      result = described_class.new(invite: invite, user: invitee).call

      expect(result).not_to be_success
    end
  end
end
