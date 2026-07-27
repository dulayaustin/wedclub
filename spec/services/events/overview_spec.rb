require "rails_helper"

RSpec.describe Events::Overview do
  let(:account) { create(:account, time_zone: "Asia/Manila", currency: "PHP") }
  let(:event)   { create(:event, account: account, event_date: Date.new(2026, 6, 6)) }

  def snapshot = described_class.new(event: event).call

  describe "venues" do
    it "indexes venues by role" do
      ceremony = create(:event_venue, event: event, role: :ceremony)

      result = snapshot
      expect(result.venues_by_role["ceremony"]).to eq(ceremony)
      expect(result.venues_by_role["reception"]).to be_nil
    end

    it "includes cancelled venues so the page can still show their status" do
      cancelled = create(:event_venue, :cancelled, event: event, role: :reception)

      expect(snapshot.venues_by_role["reception"]).to eq(cancelled)
    end

    it "returns no venues for a fresh event" do
      expect(snapshot.venues_by_role).to eq({})
    end
  end

  describe "suppliers" do
    it "counts suppliers by status" do
      create(:event_supplier, event: event, status: :booked)
      create(:event_supplier, event: event, status: :booked)
      create(:event_supplier, event: event, status: :prospective)
      create(:event_supplier, :cancelled, event: event)

      result = snapshot
      expect(result.supplier_counts).to eq("booked" => 2, "prospective" => 1, "cancelled" => 1)
      expect(result.supplier_total).to eq(4)
    end

    it "returns empty counts when there are no suppliers" do
      result = snapshot
      expect(result.supplier_counts).to eq({})
      expect(result.supplier_total).to eq(0)
    end

    it "ignores suppliers belonging to another event in the same account" do
      other_event = create(:event, account: account)
      create(:event_supplier, event: other_event, status: :booked)

      expect(snapshot.supplier_total).to eq(0)
    end
  end

  describe "guests" do
    it "counts the event's guests" do
      create_list(:guest, 3, event: event)

      expect(snapshot.guest_count).to eq(3)
    end

    it "ignores guests belonging to another event" do
      other_event = create(:event, account: account)
      create(:guest, event: other_event)

      expect(snapshot.guest_count).to eq(0)
    end
  end
end
