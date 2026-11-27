require "rails_helper"

RSpec.describe Notifications::MonthlyEventReminderJob, type: :job do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:account) { create(:account) }
  let(:owner)   { create(:user) }

  before do
    account.account_users.create!(user: owner, owner: true)
    travel_to Time.zone.local(2026, 12, 1, 9, 0)
  end

  after { travel_back }

  def enqueued_reminder_recipients
    enqueued_jobs
      .select { |job| job["job_class"] == "ActionMailer::MailDeliveryJob" && job["arguments"].first == "EventReminderMailer" }
      .map { |job| job["arguments"].last["params"]["user"]["_aj_globalid"] }
  end

  it "emails every account user about their upcoming event" do
    collaborator = create(:user)
    account.account_users.create!(user: collaborator)
    create(:event, account: account, event_date: 3.months.from_now)

    described_class.perform_now

    expect(enqueued_reminder_recipients).to contain_exactly(owner.to_global_id.to_s, collaborator.to_global_id.to_s)
    expect(owner.email_subscriptions.monthly_reminder.sole.last_sent_at).to eq(Time.current)
  end

  it "sends one email per user covering all of their upcoming events" do
    create(:event, account: account, event_date: 2.months.from_now)
    create(:event, account: account, event_date: 5.months.from_now)

    expect { described_class.perform_now }
      .to have_enqueued_mail(EventReminderMailer, :monthly).once
  end

  it "skips past events and events without a date" do
    create(:event, account: account, event_date: 1.day.ago)
    create(:event, account: account, event_date: nil)

    expect { described_class.perform_now }.not_to have_enqueued_mail(EventReminderMailer, :monthly)
  end

  it "skips users who unsubscribed" do
    create(:email_subscription, :unsubscribed, user: owner, category: :monthly_reminder)
    create(:event, account: account, event_date: 3.months.from_now)

    expect { described_class.perform_now }.not_to have_enqueued_mail(EventReminderMailer, :monthly)
  end

  it "still sends when the user only opted out of another category" do
    create(:email_subscription, :unsubscribed, user: owner, category: :promotion)
    create(:event, account: account, event_date: 3.months.from_now)

    expect { described_class.perform_now }.to have_enqueued_mail(EventReminderMailer, :monthly).once
  end

  it "skips users who have not confirmed their email" do
    owner.update_column(:confirmed_at, nil)
    create(:event, account: account, event_date: 3.months.from_now)

    expect { described_class.perform_now }.not_to have_enqueued_mail(EventReminderMailer, :monthly)
  end

  it "leaves out members with limited access" do
    coordinator = create(:user)
    account.account_users.create!(user: coordinator, access_level: :limited)
    create(:event, account: account, event_date: 3.months.from_now)

    described_class.perform_now

    expect(enqueued_reminder_recipients).to eq([ owner.to_global_id.to_s ])
  end

  it "does not resend within the same month" do
    create(:event, account: account, event_date: 3.months.from_now)
    described_class.perform_now

    expect { described_class.perform_now }.not_to have_enqueued_mail(EventReminderMailer, :monthly)
  end

  it "sends again the following month" do
    create(:event, account: account, event_date: 3.months.from_now)
    described_class.perform_now

    travel_to Time.zone.local(2027, 1, 1, 9, 0)

    expect { described_class.perform_now }.to have_enqueued_mail(EventReminderMailer, :monthly).once
  end
end
