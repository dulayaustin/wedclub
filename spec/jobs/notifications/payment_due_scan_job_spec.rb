require "rails_helper"

RSpec.describe Notifications::PaymentDueScanJob, type: :job do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:account)      { create(:account, name: "Smith Wedding", currency: "PHP") }
  let(:owner)        { create(:user) }
  let(:collaborator) { create(:user) }
  let(:event)        { create(:event, account: account, title: "Smith & Cruz Wedding") }
  let(:supplier)     { create(:event_supplier, event: event, name: "Blooms Florist") }

  before do
    account.account_users.create!(user: owner, owner: true)
    account.account_users.create!(user: collaborator)
  end

  def today = account.in_zone { Time.zone.today }

  def add_term_due_today
    create(:payment_term, :fixed, payable: supplier,
           description: "Reservation", due_date: today)
  end

  def add_term_due_on(date)
    create(:payment_term, :fixed, payable: supplier, description: "Reservation", due_date: date)
  end

  describe "#perform" do
    it "records the milestone once and fans it out to every account user" do
      term = add_term_due_today

      expect { described_class.perform_now }
        .to change(Activity, :count).by(1)
        .and change(Notification, :count).by(2)

      activity = Activity.sole
      expect(activity.subject).to eq(term)
      expect(activity.account).to eq(account)
      expect(activity).to be_kind_payment_due_today
      expect(activity).to be_system

      expect(Notification.pluck(:user_id)).to match_array([ owner.id, collaborator.id ])
      expect(Notification.pluck(:account_id).uniq).to eq([ account.id ])
    end

    it "leaves out members with limited access" do
      coordinator = create(:user)
      account.account_users.create!(user: coordinator, role: :coordinator, access_level: :limited)
      add_term_due_today

      described_class.perform_now

      expect(Notification.pluck(:user_id)).not_to include(coordinator.id)
    end

    it "builds a title, body and link from the payable" do
      add_term_due_today
      described_class.perform_now

      activity = Activity.sole
      expect(activity.title).to eq("Payment due today: Blooms Florist (Smith & Cruz Wedding)")
      expect(activity.body).to include("Reservation")
      expect(activity.body).to include("due")
      expect(activity.url).to eq("/event_suppliers/#{supplier.id}")
    end

    it "is idempotent — a second run creates nothing and sends nothing" do
      add_term_due_today
      described_class.perform_now

      expect { described_class.perform_now }.not_to change(Activity, :count)
      expect { described_class.perform_now }.not_to change(Notification, :count)

      expect do
        perform_enqueued_jobs(only: ActionMailer::MailDeliveryJob) { described_class.perform_now }
      end.not_to change { ActionMailer::Base.deliveries.size }
    end

    it "enqueues one digest per user with new notifications" do
      add_term_due_today

      expect { described_class.perform_now }
        .to have_enqueued_job(ActionMailer::MailDeliveryJob).twice
    end

    it "does nothing when no term has hit a milestone" do
      create(:payment_term, :fixed, payable: supplier,
             due_date: account.in_zone { Time.zone.today } + 60)

      expect { described_class.perform_now }.not_to change(Activity, :count)
      expect { described_class.perform_now }.not_to change(Notification, :count)
      expect { described_class.perform_now }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
    end

    it "does not notify users of a different account" do
      add_term_due_today
      outsider = create(:user)
      create(:account).account_users.create!(user: outsider, owner: true)

      described_class.perform_now

      expect(Notification.where(user: outsider)).to be_empty
    end

    it "stamps emailed_at on every notification it sends" do
      add_term_due_today
      described_class.perform_now

      expect(Notification.pending_email).to be_empty
    end
  end

  describe "overdue email grace period" do
    let(:grace_days) { described_class::OVERDUE_EMAIL_GRACE_DAYS }

    it "notifies in-app the day after the due date without emailing" do
      add_term_due_on(today - 1)

      expect { described_class.perform_now }.to change(Notification, :count).by(2)

      expect(Activity.sole).to be_kind_payment_overdue
      expect(Notification.pending_email.count).to eq(2)
      expect(ActionMailer::MailDeliveryJob).not_to have_been_enqueued
    end

    it "holds the digest back for the whole grace period" do
      add_term_due_on(today - grace_days + 1)

      expect { described_class.perform_now }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
    end

    it "emails a notification recorded earlier once the grace period elapses" do
      add_term_due_on(today - 1)
      described_class.perform_now
      expect(Notification.pending_email.count).to eq(2)

      travel_to((grace_days - 1).days.from_now) do
        expect { described_class.perform_now }
          .to have_enqueued_job(ActionMailer::MailDeliveryJob).twice
      end

      expect(Notification.pending_email).to be_empty
      expect(Activity.count).to eq(1)
    end

    it "emails straight away when the term is already past the grace period" do
      add_term_due_on(today - grace_days)

      expect { described_class.perform_now }
        .to have_enqueued_job(ActionMailer::MailDeliveryJob).twice
    end

    it "does not resend once emailed" do
      add_term_due_on(today - grace_days)
      described_class.perform_now

      expect { described_class.perform_now }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
    end

    it "does not email once the term is paid within the grace period" do
      term = add_term_due_on(today - 1)
      described_class.perform_now

      create(:remittance, payable: supplier, payment_term: term, amount: term.absolute_amount)

      travel_to((grace_days - 1).days.from_now) do
        expect { described_class.perform_now }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
      end
    end

    it "still emails when the term is only partly paid" do
      term = add_term_due_on(today - 1)
      described_class.perform_now

      create(:remittance, payable: supplier, payment_term: term, amount: term.absolute_amount / 2)

      travel_to((grace_days - 1).days.from_now) do
        expect { described_class.perform_now }
          .to have_enqueued_job(ActionMailer::MailDeliveryJob).twice
      end
    end

    it "sends an overdue subject line" do
      add_term_due_on(today - grace_days)

      perform_enqueued_jobs(only: ActionMailer::MailDeliveryJob) { described_class.perform_now }

      expect(ActionMailer::Base.deliveries.map(&:subject).uniq)
        .to eq([ "Overdue payments for Smith Wedding" ])
    end
  end
end
