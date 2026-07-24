require 'rails_helper'

RSpec.describe Devise::Mailer, type: :mailer do
  describe '#confirmation_instructions' do
    let(:user) { create(:user, :unconfirmed, first_name: "Ada", email: "ada@example.com") }
    let(:mail) { described_class.confirmation_instructions(user, user.confirmation_token) }

    it 'addresses the user with a confirmation subject' do
      expect(mail.to).to eq([ "ada@example.com" ])
      expect(mail.subject).to match(/confirm/i)
    end

    it 'greets the user and includes the confirmation link' do
      body = mail.body.encoded
      expect(body).to include("Ada")
      expect(body).to include(user.confirmation_token)
    end
  end
end
