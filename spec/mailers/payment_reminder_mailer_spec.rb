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
      expect(mail.subject).to eq("Upcoming payments for Smith Wedding")
    end

    context 'when the digest carries an overdue payment' do
      let(:activity) do
        create(:activity, account: account, kind: :payment_overdue,
               title: "Overdue payment: Blooms Florist",
               body:  "Reservation — ₱10,000.00 — due Jan 8, 2026",
               url:   "/event_suppliers/42")
      end

      it 'announces the payments as past due' do
        expect(mail.subject).to eq("Overdue payments for Smith Wedding")

        html, text = mail.body.parts.map { |part| part.body.encoded }
        [ html, text ].each { |body| expect(body).to include("Payments past due") }
      end
    end

    it 'lists each notification in both html and text parts' do
      html, text = mail.body.parts.map { |part| part.body.encoded }

      [ html, text ].each do |body|
        expect(body).to include("Payment due today: Blooms Florist")
        expect(body).to include("Reservation")
      end
    end

    context 'with a mix of milestones' do
      def notification_for(kind, title, reference_date)
        create(:notification, user: user,
               activity: create(:activity, account: account, kind: kind, title: title,
                                reference_date: reference_date))
      end

      let(:notifications) do
        [
          notification_for(:payment_due_soon,  "Upcoming payment: Cake Co", Date.new(2026, 1, 20)),
          notification_for(:payment_overdue,   "Overdue payment: Blooms Florist", Date.new(2026, 1, 8)),
          notification_for(:payment_due_today, "Payment due today: Grand Ballroom", Date.new(2026, 1, 15)),
          notification_for(:payment_overdue,   "Overdue payment: String Quartet", Date.new(2026, 1, 2))
        ]
      end

      it 'lists the most urgent first, oldest due date leading each kind' do
        text = mail.body.parts.last.body.encoded

        expect(text.scan(/Overdue payment: String Quartet|Overdue payment: Blooms Florist|Payment due today: Grand Ballroom|Upcoming payment: Cake Co/))
          .to eq([
            "Overdue payment: String Quartet",
            "Overdue payment: Blooms Florist",
            "Payment due today: Grand Ballroom",
            "Upcoming payment: Cake Co"
          ])
      end
    end

    it 'links to the payable with an absolute url' do
      expect(mail.body.encoded).to include("/event_suppliers/42")
      expect(mail.body.encoded).to match(%r{https?://[^/]+/event_suppliers/42})
    end
  end
end
