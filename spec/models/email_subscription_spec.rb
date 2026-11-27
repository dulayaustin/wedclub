require "rails_helper"

RSpec.describe EmailSubscription, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }

  it { is_expected.to belong_to(:user) }

  describe ".for" do
    it "creates a subscribed row the first time" do
      email_subscription = described_class.for(user: user, category: :monthly_reminder)

      expect(email_subscription).to be_persisted
      expect(email_subscription).to be_subscribed
    end

    it "returns the existing row for the same category" do
      existing = create(:email_subscription, user: user, category: :news)

      expect(described_class.for(user: user, category: :news)).to eq(existing)
    end

    it "keeps categories independent" do
      create(:email_subscription, :unsubscribed, user: user, category: :promotion)

      expect(described_class.for(user: user, category: :news)).to be_subscribed
    end
  end

  it "rejects a duplicate category for the same user" do
    create(:email_subscription, user: user, category: :news)

    expect(build(:email_subscription, user: user, category: :news)).not_to be_valid
  end

  describe "#unsubscribe! and #resubscribe!" do
    it "toggles the subscription and keeps the first unsubscribe time" do
      email_subscription = create(:email_subscription, user: user)

      email_subscription.unsubscribe!
      first_unsubscribed_at = email_subscription.unsubscribed_at
      travel 1.day
      email_subscription.unsubscribe!
      expect(email_subscription.reload.unsubscribed_at).to eq(first_unsubscribed_at)

      email_subscription.resubscribe!
      expect(email_subscription.reload).to be_subscribed
    end
  end

  describe ".all_for" do
    it "returns one subscription per category without creating rows" do
      existing = create(:email_subscription, :unsubscribed, user: user, category: :news)

      email_subscriptions = described_class.all_for(user)

      expect(email_subscriptions.map(&:category)).to eq(described_class.categories.keys)
      expect(email_subscriptions).to include(existing)
      expect(described_class.count).to eq(1)
    end
  end

  describe "#subscribed=" do
    it "maps the form value onto unsubscribed_at" do
      email_subscription = create(:email_subscription, user: user)

      email_subscription.update!(subscribed: "0")
      expect(email_subscription).not_to be_subscribed

      email_subscription.update!(subscribed: "1")
      expect(email_subscription).to be_subscribed
    end
  end

  describe "#sent_since?" do
    it "compares the last send to the given time" do
      email_subscription = create(:email_subscription, user: user, last_sent_at: 2.days.ago)

      expect(email_subscription.sent_since?(3.days.ago)).to be(true)
      expect(email_subscription.sent_since?(1.day.ago)).to be(false)
      expect(build(:email_subscription).sent_since?(1.day.ago)).to be(false)
    end
  end

  describe ".find_by_token_for" do
    it "resolves the unsubscribe token back to its row" do
      email_subscription = create(:email_subscription, user: user)

      expect(described_class.find_by_token_for(:unsubscribe, email_subscription.unsubscribe_token)).to eq(email_subscription)
    end
  end
end
