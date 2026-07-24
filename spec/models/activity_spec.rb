require "rails_helper"

RSpec.describe Activity, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:subject) }
    it { is_expected.to belong_to(:actor).class_name("User").optional }
    it { is_expected.to have_many(:notifications).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
  end

  describe "kind enum" do
    it "exposes the three payment milestones with a prefix" do
      expect(described_class.kinds.keys)
        .to contain_exactly("payment_due_soon", "payment_due_today", "payment_overdue")
      expect(build(:activity, kind: :payment_overdue)).to be_kind_payment_overdue
    end
  end

  describe "#system?" do
    it "is true without an actor and false with one" do
      expect(build(:activity)).to be_system
      expect(build(:activity, :by_user)).not_to be_system
    end
  end

  describe "data" do
    it "defaults to an empty hash and round-trips structured metadata" do
      expect(create(:activity).data).to eq({})

      activity = create(:activity, data: { "changed" => [ "actual_cost" ] })
      expect(activity.reload.data).to eq({ "changed" => [ "actual_cost" ] })
    end
  end

  describe "#notify!" do
    let(:account) { create(:account) }
    let(:users)   { create_list(:user, 2) }
    let(:activity) { create(:activity, account: account) }

    it "creates one notification per user" do
      expect { activity.notify!(users) }.to change(Notification, :count).by(2)
      expect(activity.notifications.map(&:user)).to match_array(users)
    end

    it "returns only the notifications it created" do
      expect(activity.notify!(users).size).to eq(2)
      expect(activity.notify!(users)).to be_empty
    end

    it "does not double-notify the same user" do
      activity.notify!(users)
      expect { activity.notify!(users) }.not_to change(Notification, :count)
    end

    it "stamps the account onto each notification" do
      activity.notify!(users)
      expect(activity.notifications.map(&:account).uniq).to eq([ account ])
    end
  end

  describe "the payment milestone index" do
    it "refuses a second milestone of the same kind for one subject" do
      existing = create(:activity, kind: :payment_due_today)

      duplicate = described_class.new(
        account: existing.account,
        subject: existing.subject,
        kind:    :payment_due_today,
        title:   "dupe"
      )

      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows the same subject to repeat for a non-payment kind" do
      existing = create(:activity)

      # No activity kind is defined yet, so exercise the index predicate
      # directly with a kind outside the payment range.
      row = {
        account_id:   existing.account_id,
        subject_type: existing.subject_type,
        subject_id:   existing.subject_id,
        kind:         99,
        title:        "activity",
        data:         {},
        created_at:   Time.current,
        updated_at:   Time.current
      }

      expect { described_class.insert_all!([ row, row ]) }.to change(described_class, :count).by(2)
    end

    it "covers every payment milestone kind in PAYMENT_MILESTONE_KINDS" do
      expect(described_class::PAYMENT_MILESTONE_KINDS).to match_array(described_class.kinds.keys)
    end
  end

  describe "cleanup" do
    it "is destroyed with its subject, taking notifications with it" do
      activity = create(:activity)
      activity.notify!([ create(:user) ])

      expect { activity.subject.destroy }
        .to change(described_class, :count).by(-1)
        .and change(Notification, :count).by(-1)
    end

    it "keeps the activity when its actor is deleted" do
      activity = create(:activity, :by_user)

      expect { activity.actor.destroy }.not_to change(described_class, :count)
      expect(activity.reload.actor).to be_nil
    end
  end
end
