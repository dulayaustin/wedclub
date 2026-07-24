require "rails_helper"

RSpec.describe Notification, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:activity) }
  end

  describe "delegation to the activity" do
    let(:activity) do
      create(:activity, title: "Payment due today: Blooms", body: "Reservation", url: "/x/1")
    end
    let(:notification) { create(:notification, activity: activity) }

    it "reads its content from the activity" do
      expect(notification.title).to eq("Payment due today: Blooms")
      expect(notification.body).to eq("Reservation")
      expect(notification.url).to eq("/x/1")
      expect(notification.kind).to eq(activity.kind)
      expect(notification.subject).to eq(activity.subject)
      expect(notification.reference_date).to eq(activity.reference_date)
    end

    it "reflects an edit to the activity" do
      activity.update!(title: "Changed")
      expect(notification.reload.title).to eq("Changed")
    end
  end

  describe "scopes" do
    let!(:unread) { create(:notification) }
    let!(:read)   { create(:notification, :read) }

    it "unread returns only notifications without read_at" do
      expect(described_class.unread).to contain_exactly(unread)
    end

    it "recent orders by the activity, newest first" do
      expect(described_class.recent.first).to eq(read)
    end

    it "with_content preloads the activity and its actor" do
      relation = described_class.with_content.to_a
      expect(relation.first.association(:activity)).to be_loaded
    end
  end

  describe "#read? and #mark_as_read!" do
    it "reflects and stamps read_at" do
      notification = create(:notification)
      expect(notification).not_to be_read

      expect { notification.mark_as_read! }.to change { notification.reload.read? }.from(false).to(true)
    end
  end

  describe "one delivery per user per activity" do
    it "refuses a duplicate" do
      existing = create(:notification)

      duplicate = described_class.new(
        user: existing.user, account: existing.account, activity: existing.activity
      )

      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end
end
