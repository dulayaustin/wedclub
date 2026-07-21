require 'rails_helper'

RSpec.describe PaymentReminderMailer, type: :mailer do
  describe '#due_digest' do
    let(:account) { create(:account, name: "Smith Wedding") }
    let(:user)    { create(:user, first_name: "Ada", email: "ada@example.com") }
    let(:activity) do
      create(:activity, account: account,
             title: "Payment due today: Blooms Florist",
             body:  "Reservation — ₱10,000.00 — due Jan 15, 2026",
             url:   "/event_suppliers/42")
    end
    let(:notifications) { [ create(:notification, user: user, activity: activity) ] }
    let(:mail) do
      described_class.with(user: user, account: account, notifications: notifications).due_digest
    end

    it 'addresses the recipient with a descriptive subject' do
      expect(mail.to).to eq([ "ada@example.com" ])
      expect(mail.subject).to include("Smith Wedding")
    end

    it 'lists each notification in both html and text parts' do
      html, text = mail.body.parts.map { |part| part.body.encoded }

      [ html, text ].each do |body|
        expect(body).to include("Payment due today: Blooms Florist")
        expect(body).to include("Reservation")
      end
    end

    it 'links to the payable with an absolute url' do
      expect(mail.body.encoded).to include("/event_suppliers/42")
      expect(mail.body.encoded).to match(%r{https?://[^/]+/event_suppliers/42})
    end
  end
end
