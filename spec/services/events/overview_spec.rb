require "rails_helper"

RSpec.describe Events::Overview do
  include ActiveSupport::Testing::TimeHelpers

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

  describe "without cancelled bookings" do
    def snapshot = described_class.new(event: event, include_cancelled: false).call

    it "leaves cancelled venues unassigned" do
      create(:event_venue, :cancelled, event: event, role: :reception)

      expect(snapshot.venues_by_role["reception"]).to be_nil
    end

    it "counts only suppliers that are not cancelled" do
      create(:event_supplier, :booked, event: event)
      create(:event_supplier, :cancelled, event: event)

      result = snapshot
      expect(result.supplier_total).to eq(1)
      expect(result.supplier_counts).to eq("booked" => 1)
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

    it "counts only attending guests as attending" do
      create_list(:guest, 2, event: event, rsvp_status: :attending)
      create(:guest, event: event, rsvp_status: :declined)
      create(:guest, event: event, rsvp_status: :no_reply)

      expect(snapshot.attending_guest_count).to eq(2)
      expect(snapshot.guest_count).to eq(4)
    end
  end

  describe "upcoming payments" do
    let(:supplier) { create(:event_supplier, event: event, status: :booked, name: "Bloom Florals", actual_cost: 10_000) }
    let(:venue)    { create(:event_venue, event: event, role: :ceremony, status: :booked, name: "St. Peter's", actual_cost: 50_000) }

    around { |example| travel_to(Time.zone.local(2026, 5, 1, 12)) { example.run } }

    def upcoming = snapshot.upcoming_payments

    it "orders supplier and venue terms by nearest due date" do
      later   = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 5, 20))
      soonest = create(:payment_term, :fixed, payable: venue, due_date: Date.new(2026, 5, 5))
      middle  = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 5, 10))

      expect(upcoming.map(&:payment_term)).to eq([ soonest, middle, later ])
      expect(upcoming.map(&:payable)).to eq([ venue, supplier, supplier ])
    end

    it "lists every payment due this month and next month" do
      terms = (1..12).map { |day| create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 5, day + 1)) }

      expect(upcoming.map(&:payment_term)).to eq(terms)
    end

    it "includes terms due on the last day of next month" do
      boundary = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 6, 30))

      expect(upcoming.map(&:payment_term)).to eq([ boundary ])
    end

    it "excludes terms due after next month" do
      create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 7, 1))

      expect(upcoming).to be_empty
    end

    it "keeps the whole of next month in view late in the current month" do
      travel_to(Time.zone.local(2026, 5, 31, 12))
      included = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 6, 30))
      create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 7, 1))

      expect(upcoming.map(&:payment_term)).to eq([ included ])
    end

    it "reports the remaining amount after partial payments" do
      term = create(:payment_term, :fixed, payable: supplier, amount_value: 1_000, due_date: Date.new(2026, 5, 10))
      create(:remittance, payable: supplier, payment_term: term, amount: 400)

      expect(upcoming.first.amount).to eq(600)
    end

    it "totals the remaining amounts within each month" do
      partially_paid = create(:payment_term, :fixed, payable: supplier, amount_value: 1_000, due_date: Date.new(2026, 5, 10))
      create(:remittance, payable: supplier, payment_term: partially_paid, amount: 400)
      create(:payment_term, :fixed, payable: venue, amount_value: 2_500, due_date: Date.new(2026, 6, 15))
      create(:payment_term, :fixed, payable: venue, amount_value: 9_999, due_date: Date.new(2026, 7, 1))

      expect(snapshot.upcoming_payment_months.map(&:total)).to eq([ 600, 2_500 ])
    end

    it "groups upcoming payments by due month with a total for each" do
      april = create(:payment_term, :fixed, payable: supplier, amount_value: 300, due_date: Date.new(2026, 4, 20))
      may_first = create(:payment_term, :fixed, payable: supplier, amount_value: 1_000, due_date: Date.new(2026, 5, 10))
      may_second = create(:payment_term, :fixed, payable: venue, amount_value: 2_000, due_date: Date.new(2026, 5, 25))
      june = create(:payment_term, :fixed, payable: venue, amount_value: 2_500, due_date: Date.new(2026, 6, 15))

      months = snapshot.upcoming_payment_months

      expect(months.map(&:month)).to eq([ Date.new(2026, 4, 1), Date.new(2026, 5, 1), Date.new(2026, 6, 1) ])
      expect(months.map { |payment_month| payment_month.payments.map(&:payment_term) }).to eq([ [ april ], [ may_first, may_second ], [ june ] ])
      expect(months.map(&:total)).to eq([ 300, 3_000, 2_500 ])
    end

    it "has no months when nothing is upcoming" do
      expect(snapshot.upcoming_payment_months).to be_empty
    end

    it "resolves percentage terms against the payable's cost" do
      create(:payment_term, :percentage, payable: supplier, percentage: 50, due_date: Date.new(2026, 5, 10))

      expect(upcoming.first.amount).to eq(5_000)
    end

    it "excludes fully paid terms" do
      term = create(:payment_term, :fixed, payable: supplier, amount_value: 1_000, due_date: Date.new(2026, 5, 10))
      create(:remittance, payable: supplier, payment_term: term, amount: 1_000)

      expect(upcoming).to be_empty
    end

    it "excludes terms of cancelled payables" do
      cancelled = create(:event_supplier, :cancelled, event: event)
      create(:payment_term, :fixed, payable: cancelled, due_date: Date.new(2026, 5, 10))

      expect(upcoming).to be_empty
    end

    it "excludes terms belonging to another event" do
      other_supplier = create(:event_supplier, event: create(:event, account: account))
      create(:payment_term, :fixed, payable: other_supplier, due_date: Date.new(2026, 5, 10))

      expect(upcoming).to be_empty
    end

    it "excludes terms without a resolvable due date" do
      undated_event    = create(:event, account: account, event_date: nil)
      undated_supplier = create(:event_supplier, event: undated_event)
      create(:payment_term, :fixed, :before_event, payable: undated_supplier)

      expect(described_class.new(event: undated_event).call.upcoming_payments).to be_empty
    end

    it "includes unpaid overdue terms first and flags them" do
      overdue = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 4, 20))
      pending = create(:payment_term, :fixed, payable: supplier, due_date: Date.new(2026, 5, 10))

      expect(upcoming.map(&:payment_term)).to eq([ overdue, pending ])
      expect(upcoming.map(&:overdue?)).to eq([ true, false ])
    end
  end
end
