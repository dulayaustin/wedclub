require 'rails_helper'

RSpec.describe Accounts::InviteCollaborator do
  let(:account) { create(:account) }
  let(:owner)   { create(:user) }

  before { create(:account_user, :owner, account: account, user: owner) }

  describe '#call' do
    it 'creates a pending invite and enqueues the mailer' do
      expect do
        result = described_class.new(account: account, inviter: owner,
                                     params: { email: 'Groom@Example.com', role: 'groom' }).call
        expect(result).to be_success
        expect(result.invite.email).to eq('groom@example.com')
        expect(result.invite.role).to eq('groom')
      end.to change(AccountCollaboratorInvite, :count).by(1)
        .and have_enqueued_mail(AccountCollaboratorMailer, :invite)
    end

    it 'stores the requested access level' do
      result = described_class.new(account: account, inviter: owner,
                                   params: { email: 'c@example.com', role: 'coordinator', access_level: 'limited' }).call

      expect(result.invite).to be_access_level_limited
    end

    it 'falls back to the default access level for the role' do
      coordinator = described_class.new(account: account, inviter: owner,
                                        params: { email: 'c@example.com', role: 'coordinator' }).call.invite
      groom = described_class.new(account: account, inviter: owner,
                                  params: { email: 'g@example.com', role: 'groom' }).call.invite

      expect(coordinator).to be_access_level_limited
      expect(groom).to be_access_level_full
    end

    it 'rejects an unknown access level' do
      result = described_class.new(account: account, inviter: owner,
                                   params: { email: 'c@example.com', role: 'coordinator', access_level: 'admin' }).call

      expect(result).not_to be_success
      expect(result.invite.errors[:access_level]).to be_present
    end

    it 'rejects an email that is already a member' do
      member = create(:user, email: 'member@example.com')
      create(:account_user, account: account, user: member)

      result = described_class.new(account: account, inviter: owner,
                                   params: { email: 'member@example.com', role: 'bride' }).call

      expect(result).not_to be_success
      expect(result.error).to be_present
    end

    it 'refreshes an existing pending invite instead of duplicating' do
      first = described_class.new(account: account, inviter: owner,
                                  params: { email: 'p@example.com', role: 'coordinator' }).call.invite

      expect do
        result = described_class.new(account: account, inviter: owner,
                                     params: { email: 'p@example.com', role: 'bride' }).call
        expect(result).to be_success
        expect(result.invite.id).to eq(first.id)
        expect(result.invite.role).to eq('bride')
        expect(result.invite.token).not_to eq(first.token)
      end.not_to change(AccountCollaboratorInvite, :count)
    end

    it 'renews an expired invite so it is pending again' do
      expired_invite = described_class.new(account: account, inviter: owner,
                                           params: { email: 'late@example.com', role: 'bride' }).call.invite
      expired_invite.update!(expires_at: 1.day.ago)

      result = described_class.new(account: account, inviter: owner,
                                   params: { email: 'late@example.com', role: 'bride' }).call

      expect(result).to be_success
      expect(result.invite.id).to eq(expired_invite.id)
      expect(result.invite.expires_at).to be > 13.days.from_now
      expect(account.account_collaborator_invites.pending).to include(expired_invite)
    end
  end
end
