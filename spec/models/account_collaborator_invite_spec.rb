require 'rails_helper'

RSpec.describe AccountCollaboratorInvite, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should belong_to(:inviter).class_name('User') }
    it { should belong_to(:accepted_by).class_name('User').optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_presence_of(:role) }

    it 'rejects a malformed email' do
      invite = build(:account_collaborator_invite, email: 'not-an-email')
      expect(invite).not_to be_valid
      expect(invite.errors[:email]).to be_present
    end

    it 'rejects an email that already belongs to a member' do
      account = create(:account)
      member  = create(:user, email: 'member@example.com')
      create(:account_user, account: account, user: member)

      invite = build(:account_collaborator_invite, account: account, email: 'member@example.com')
      expect(invite).not_to be_valid
      expect(invite.errors[:email]).to include('is already a member of this account')
    end
  end

  describe 'normalization and defaults' do
    it 'downcases and strips the email' do
      invite = create(:account_collaborator_invite, email: '  PARTNER@Example.COM ')
      expect(invite.email).to eq('partner@example.com')
    end

    it 'generates a token' do
      invite = create(:account_collaborator_invite)
      expect(invite.token).to be_present
    end

    it 'defaults expires_at into the future' do
      invite = described_class.create!(account: create(:account), inviter: create(:user),
                                       email: 'a@b.com', role: :bride)
      expect(invite.expires_at).to be > Time.current
    end
  end

  describe 'status helpers' do
    it 'is pending when neither accepted nor expired' do
      expect(build(:account_collaborator_invite)).to be_pending
    end

    it 'is accepted once accepted_at is set' do
      invite = build(:account_collaborator_invite, :accepted)
      expect(invite).to be_accepted
      expect(invite).not_to be_pending
    end

    it 'is expired past expires_at' do
      invite = build(:account_collaborator_invite, :expired)
      expect(invite).to be_expired
      expect(invite).not_to be_pending
    end
  end

  describe 'pending uniqueness' do
    it 'forbids two pending invites for the same email on an account' do
      account = create(:account)
      create(:account_collaborator_invite, account: account, email: 'dup@example.com')

      expect do
        described_class.create!(account: account, inviter: create(:user),
                                email: 'dup@example.com', role: :coordinator)
      end.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe '.default_access_level_for' do
    it 'limits a coordinator' do
      expect(described_class.default_access_level_for(:coordinator)).to eq('limited')
    end

    it 'gives the bride and groom full access' do
      expect(described_class.default_access_level_for(:bride)).to eq('full')
      expect(described_class.default_access_level_for('groom')).to eq('full')
    end
  end

  describe 'roles offered by the account' do
    it 'only invites coordinators into a business account' do
      invite = build(:account_collaborator_invite, account: create(:account, :business), role: :bride)

      expect(invite).not_to be_valid
      expect(invite.errors[:role]).to include("is not available for this account")
    end

    it 'invites any role into a couple account' do
      expect(build(:account_collaborator_invite, account: create(:account), role: :groom)).to be_valid
    end
  end
end
