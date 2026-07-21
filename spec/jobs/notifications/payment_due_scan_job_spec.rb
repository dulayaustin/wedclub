require "rails_helper"

RSpec.describe Notifications::PaymentDueScanJob, type: :job do
  include ActiveJob::TestHelper

  let(:account)      { create(:account, name: "Smith Wedding", currency: "PHP") }
  let(:owner)        { create(:user) }
  let(:collaborator) { create(:user) }
  let(:event)        { create(:event, account: account) }
  let(:supplier)     { create(:event_supplier, event: event, name: "Blooms Florist") }

  before do
    account.account_users.create!(user: owner, owner: true)
    account.account_users.create!(user: collaborator)
  end

  def add_term_due_today
    create(:payment_term, :fixed, payable: supplier,
           description: "Reservation", due_date: account.in_zone { Time.zone.today })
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

    it "builds a title, body and link from the payable" do
      add_term_due_today
      described_class.perform_now

      activity = Activity.sole
      expect(activity.title).to eq("Payment due today: Blooms Florist")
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
  end
end
