require "rails_helper"

RSpec.describe PaymentTerms::DueScan do
  let(:account) { create(:account, time_zone: "Asia/Manila") }
  let(:event)   { create(:event, account: account, event_date: Date.new(2026, 6, 6)) }
  let(:today)   { Date.new(2026, 1, 15) }

  def scan = described_class.new(account: account, today: today).call

  def term_due_on(date, payable: create(:event_supplier, event: event), **attrs)
    create(:payment_term, :fixed, payable: payable, due_date: date, **attrs)
  end

  describe "milestone classification" do
    it "flags a term due today as payment_due_today" do
      term = term_due_on(today)

      hits = scan.hits
      expect(hits.map(&:payment_term)).to eq([ term ])
      expect(hits.first.kind).to eq(:payment_due_today)
      expect(hits.first.due_date).to eq(today)
    end

    it "flags a term past its due date as payment_overdue" do
      term_due_on(today - 1)

      expect(scan.hits.map(&:kind)).to eq([ :payment_overdue ])
    end

    it "flags a term at the far edge of the lead window as payment_due_soon" do
      term_due_on(today + described_class::LEAD_DAYS)

      expect(scan.hits.map(&:kind)).to eq([ :payment_due_soon ])
    end

    it "ignores a term one day beyond the lead window" do
      term_due_on(today + described_class::LEAD_DAYS + 1)

      expect(scan.hits).to be_empty
    end
  end

  describe "due date resolution" do
    it "uses the explicit due_date override when present" do
      term_due_on(today)

      expect(scan.hits.first.due_date).to eq(today)
    end

    it "falls back to computed_due_date when no override is stored" do
      supplier = create(:event_supplier, :booked, event: event, booked_at: today - 3.days)
      term = create(:payment_term, :fixed, :after_booked,
                    payable: supplier, due_date: nil, offset_value: 3, offset_unit: :days)

      expect(term[:due_date]).to be_nil
      expect(term.due_date.to_date).to eq(today)
      expect(scan.hits.map(&:kind)).to eq([ :payment_due_today ])
    end

    it "skips a term whose due date cannot be resolved" do
      supplier = create(:event_supplier, event: event)
      supplier.event.update!(event_date: nil)
      create(:payment_term, :fixed, :before_event, payable: supplier, due_date: nil)

      expect(scan.hits).to be_empty
    end
  end

  describe "exclusions" do
    it "skips a fully paid term" do
      supplier = create(:event_supplier, event: event)
      term = term_due_on(today, payable: supplier)
      create(:remittance, payable: supplier, payment_term: term, amount: term.absolute_amount)

      expect(term.reload.payment_status).to eq(:paid)
      expect(scan.hits).to be_empty
    end

    it "still reports a partially paid term" do
      supplier = create(:event_supplier, event: event)
      term = term_due_on(today, payable: supplier)
      create(:remittance, payable: supplier, payment_term: term, amount: 1)

      expect(term.reload.payment_status).to eq(:partial)
      expect(scan.hits.map(&:payment_term)).to eq([ term ])
    end

    it "skips terms on a cancelled supplier" do
      term_due_on(today, payable: create(:event_supplier, :cancelled, event: event))

      expect(scan.hits).to be_empty
    end

    it "skips terms on a cancelled venue" do
      venue = create(:event_venue, :cancelled, event: event)
      term_due_on(today, payable: venue)

      expect(scan.hits).to be_empty
    end

    it "ignores terms belonging to another account" do
      other_event = create(:event, account: create(:account))
      term_due_on(today, payable: create(:event_supplier, event: other_event))

      expect(scan.hits).to be_empty
    end
  end

  describe "coverage across payable types" do
    it "picks up both venues and suppliers" do
      term_due_on(today, payable: create(:event_supplier, event: event))
      term_due_on(today, payable: create(:event_venue, event: event))

      expect(scan.hits.size).to eq(2)
    end
  end

  describe "default today" do
    it "resolves today in the account time zone" do
      result = described_class.new(account: account).call
      expect(result).to be_success
    end
  end
end
