require 'rails_helper'

RSpec.describe UserMailer, type: :mailer do
  describe '#account_deleted' do
    let(:mail) { described_class.with(email: "jane@example.com", first_name: "Jane").account_deleted }

    it 'confirms the deletion to the former address' do
      expect(mail.to).to eq([ "jane@example.com" ])
      expect(mail.subject).to eq("Your wedclub account has been deleted")
    end

    it 'greets the user and tells them how to report an unexpected deletion' do
      expect(mail.text_part.body.decoded).to include("Hi Jane", "privacy@wedclub.ph")
    end
  end
end
