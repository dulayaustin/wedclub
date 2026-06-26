require 'rails_helper'

RSpec.describe AccountCollaboratorMailer, type: :mailer do
  describe '#invite' do
    let(:account) { create(:account, name: "Smith Wedding") }
    let(:inviter) { create(:user, first_name: "Ada", last_name: "Smith") }
    let(:invite)  { create(:account_collaborator_invite, account: account, inviter: inviter, email: "groom@example.com", role: :groom) }
    let(:mail)    { described_class.invite(invite) }

    it 'addresses the recipient with a descriptive subject' do
      expect(mail.to).to eq([ "groom@example.com" ])
      expect(mail.subject).to include("Smith Wedding")
    end

    it 'includes the tokenized accept link' do
      expect(mail.body.encoded).to include(invite.token)
    end
  end
end
