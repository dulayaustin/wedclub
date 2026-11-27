require "rails_helper"

RSpec.describe EventReminderMailer, type: :mailer do
  include ActiveSupport::Testing::TimeHelpers

  let(:account) { create(:account) }
  let(:user)    { create(:user, first_name: "Ada", email: "ada@example.com") }
  let(:event)   { create(:event, account: account, title: "Smith Wedding", event_date: Time.zone.local(2027, 3, 1, 16, 0)) }
  let(:events)  { [ event ] }
  let(:email_subscription) { create(:email_subscription, user: user) }
  let(:mail)    { described_class.with(user: user, events: events, email_subscription: email_subscription).monthly }

  before { travel_to Time.zone.local(2026, 12, 1, 9, 0) }
  after  { travel_back }

  def bodies = mail.body.parts.map { |part| part.body.encoded }

  it "counts down to a single event in the subject" do
    expect(mail.to).to eq([ "ada@example.com" ])
    expect(mail.subject).to eq("90 days until Smith Wedding")
  end

  it "shows each event's date and countdown in both parts" do
    bodies.each do |body|
      expect(body).to include("Smith Wedding")
      expect(body).to include("March 1, 2027")
      expect(body).to include("90 days to go")
    end
  end

  it "links to an unsubscribe page from the body and the List-Unsubscribe header" do
    unsubscribe_url = "http://example.com/unsubscribe/#{email_subscription.unsubscribe_token}"

    expect(mail["List-Unsubscribe"].value).to eq("<#{unsubscribe_url}>")
    expect(mail["List-Unsubscribe-Post"].value).to eq("List-Unsubscribe=One-Click")
    bodies.each { |body| expect(body).to include(unsubscribe_url) }
  end

  context "with several upcoming events" do
    let(:events) { [ event, create(:event, account: account, title: "Cruz Wedding", event_date: Time.zone.local(2027, 6, 1, 16, 0)) ] }

    it "summarizes them in the subject" do
      expect(mail.subject).to eq("2 events coming up on Wedclub")
    end
  end

  context "when the event is today" do
    let(:event) { create(:event, account: account, title: "Smith Wedding", event_date: Time.zone.local(2026, 12, 1, 16, 0)) }

    it "celebrates the day" do
      expect(mail.subject).to eq("Smith Wedding is today!")
    end
  end
end
