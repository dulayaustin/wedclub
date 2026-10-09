require 'rails_helper'

RSpec.describe Users::Destroy do
  let(:user) { create(:user, password: "password123") }
  let(:password) { "password123" }
  let(:confirmation) { "DELETE" }

  subject(:result) { described_class.new(user: user, password: password, confirmation: confirmation).call }

  context 'with the correct password and confirmation' do
    let!(:solo_account) { create(:account).tap { |account| create(:account_user, :owner, account: account, user: user) } }
    let!(:solo_event)   { create(:event, account: solo_account) }
    let!(:guest)        { create(:guest, event: solo_event) }

    let(:other_owner)    { create(:user) }
    let!(:joined_account) { create(:account).tap { |account| create(:account_user, :owner, account: account, user: other_owner) } }
    let!(:accepted_invite) { create(:account_collaborator_invite, :accepted, account: joined_account, inviter: other_owner, email: user.email, accepted_by: user) }
    let!(:membership)      { create(:account_user, account: joined_account, user: user) }

    it 'returns a successful result' do
      expect(result).to be_success
    end

    it 'deletes the user' do
      result
      expect(User.exists?(user.id)).to be(false)
    end

    it 'deletes the accounts the user owns alone, with their events and guests' do
      result
      expect(Account.exists?(solo_account.id)).to be(false)
      expect(Event.exists?(solo_event.id)).to be(false)
      expect(Guest.exists?(guest.id)).to be(false)
    end

    it 'removes the user from accounts they joined but keeps those accounts' do
      result
      expect(AccountUser.exists?(membership.id)).to be(false)
      expect(Account.exists?(joined_account.id)).to be(true)
    end

    it 'deletes the accepted invites that hold the user email' do
      result
      expect(AccountCollaboratorInvite.exists?(accepted_invite.id)).to be(false)
    end

    it 'emails the user a deletion confirmation' do
      expect { result }.to have_enqueued_mail(UserMailer, :account_deleted)
        .with(params: { email: user.email, first_name: user.first_name }, args: [])
    end
  end

  context 'with the wrong password' do
    let(:password) { "wrong-password" }

    it 'fails on the password field and keeps the user' do
      expect(result).not_to be_success
      expect(result.errors).to eq(password: "Incorrect password.")
      expect(User.exists?(user.id)).to be(true)
    end
  end

  context 'without the confirmation phrase' do
    let(:confirmation) { "delete me" }

    it 'fails on the confirmation field and keeps the user' do
      expect(result).not_to be_success
      expect(result.errors.keys).to eq([ :confirmation ])
      expect(User.exists?(user.id)).to be(true)
    end
  end

  context 'when the user owns an account other people are members of' do
    let!(:shared_account) do
      create(:account, name: "Ana & Ben Wedding").tap do |account|
        create(:account_user, :owner, account: account, user: user)
        create(:account_user, account: account, user: create(:user))
      end
    end

    it 'refuses until ownership is transferred and deletes nothing' do
      expect(result).not_to be_success
      expect(result.errors[:base]).to include("Ana & Ben Wedding")
      expect(User.exists?(user.id)).to be(true)
      expect(Account.exists?(shared_account.id)).to be(true)
    end

    it 'does not send the deletion email' do
      expect { result }.not_to have_enqueued_mail(UserMailer, :account_deleted)
    end
  end
end
