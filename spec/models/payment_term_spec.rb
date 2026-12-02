require "rails_helper"

RSpec.describe PaymentTerm, type: :model do
  describe "associations" do
    it { should belong_to(:payable) }
    it { should have_many(:remittances).dependent(:destroy) }
  end

  describe "#currency" do
    it "delegates through the payable to the account currency" do
      account = create(:account, currency: "EUR")
      event = create(:event, account: account)
      event_venue = create(:event_venue, event: event)
      term = create(:payment_term, payable: event_venue)
      expect(term.currency).to eq("EUR")
    end
  end

  describe "enums" do
    it { should define_enum_for(:amount_type).with_values({ fixed: 0, percentage: 1 }).with_prefix }
    it { should define_enum_for(:offset_unit).with_values({ days: 0, weeks: 1, months: 2 }).with_prefix }
    it { should define_enum_for(:offset_direction).with_values({ after: 0, before: 1 }).with_prefix }
    it { should define_enum_for(:anchor).with_values({ booked_date: 0, event_date: 1 }).with_prefix }
  end

  describe "validations" do
    subject { build(:payment_term) }

    it { should validate_presence_of(:amount_value) }

    it "requires amount_value > 0" do
      term = build(:payment_term, amount_value: 0)
      expect(term).not_to be_valid
      expect(term.errors[:amount_value]).to be_present
    end

    it "allows fixed amount_value > 100" do
      term = build(:payment_term, :fixed, amount_value: 5000)
      expect(term).to be_valid
    end

    it "requires percentage when amount_type is percentage" do
      term = build(:payment_term, :percentage, percentage: nil)
      expect(term).not_to be_valid
      expect(term.errors[:percentage]).to be_present
    end

    it "rejects percentage > 100" do
      term = build(:payment_term, :percentage, percentage: 150)
      expect(term).not_to be_valid
      expect(term.errors[:percentage]).to be_present
    end

    it "rejects percentage <= 0" do
      term = build(:payment_term, :percentage, percentage: 0)
      expect(term).not_to be_valid
      expect(term.errors[:percentage]).to be_present
    end

    it "allows percentage between 1 and 100" do
      term = build(:payment_term, :percentage, percentage: 100)
      expect(term).to be_valid
    end

    it "does not require percentage when amount_type is fixed" do
      term = build(:payment_term, :fixed, percentage: nil)
      expect(term).to be_valid
    end

    it "rejects negative offset_value" do
      term = build(:payment_term, offset_value: -1)
      expect(term).not_to be_valid
      expect(term.errors[:offset_value]).to be_present
    end

    it "allows offset_value 0" do
      term = build(:payment_term, offset_value: 0)
      expect(term).to be_valid
    end
  end

  describe "#computed_due_date" do
    let(:event_date) { Date.new(2026, 12, 1) }
    let(:event)      { create(:event, event_date: event_date) }
    let(:supplier)   { create(:event_supplier, event: event) }

    it "subtracts days before event_date" do
      term = build(:payment_term, payable: supplier, offset_value: 7, offset_unit: :days,
                                  offset_direction: :before, anchor: :event_date)
      expect(term.computed_due_date.to_date).to eq(event_date - 7.days)
    end

    it "subtracts weeks before event_date" do
      term = build(:payment_term, payable: supplier, offset_value: 2, offset_unit: :weeks,
                                  offset_direction: :before, anchor: :event_date)
      expect(term.computed_due_date.to_date).to eq(event_date - 2.weeks)
    end

    it "subtracts months before event_date" do
      term = build(:payment_term, payable: supplier, offset_value: 3, offset_unit: :months,
                                  offset_direction: :before, anchor: :event_date)
      expect(term.computed_due_date.to_date).to eq(event_date - 3.months)
    end

    it "adds days after event_date" do
      term = build(:payment_term, payable: supplier, offset_value: 5, offset_unit: :days,
                                  offset_direction: :after, anchor: :event_date)
      expect(term.computed_due_date.to_date).to eq(event_date + 5.days)
    end

    it "returns nil when anchor date is missing" do
      supplier_no_event = create(:event_supplier, event: create(:event, event_date: nil))
      term = build(:payment_term, payable: supplier_no_event, anchor: :event_date)
      expect(term.computed_due_date).to be_nil
    end

    it "uses booked_at when anchor is booked_date on a supplier" do
      booked_supplier = create(:event_supplier, :booked, event: event)
      term = build(:payment_term, payable: booked_supplier, offset_value: 1, offset_unit: :days,
                                  offset_direction: :after, anchor: :booked_date)
      expect(term.computed_due_date.to_date).to eq((booked_supplier.booked_at + 1.day).to_date)
    end
  end

  describe "#due_date" do
    let(:event_date) { Date.new(2026, 12, 1) }
    let(:event)      { create(:event, event_date: event_date) }
    let(:supplier)   { create(:event_supplier, event: event) }

    it "falls back to the computed value when no override is stored" do
      term = build(:payment_term, payable: supplier, offset_value: 7, offset_unit: :days,
                                  offset_direction: :before, anchor: :event_date)
      expect(term.due_date.to_date).to eq(event_date - 7.days)
    end

    it "returns the stored override when present, ignoring offset fields" do
      override = Date.new(2026, 6, 15)
      term = build(:payment_term, payable: supplier, offset_value: 7, offset_unit: :days,
                                  offset_direction: :before, anchor: :event_date,
                                  due_date: override)
      expect(term.due_date).to eq(override)
    end

    it "returns nil when there is no override and no anchor date" do
      supplier_no_event = create(:event_supplier, event: create(:event, event_date: nil))
      term = build(:payment_term, payable: supplier_no_event, anchor: :event_date)
      expect(term.due_date).to be_nil
    end
  end

  describe "#due_date_overridden?" do
    let(:supplier) { create(:event_supplier) }

    it "is true when a due_date is stored" do
      term = build(:payment_term, payable: supplier, due_date: Date.new(2026, 6, 15))
      expect(term.due_date_overridden?).to be(true)
    end

    it "is false when no due_date is stored" do
      term = build(:payment_term, payable: supplier, due_date: nil)
      expect(term.due_date_overridden?).to be(false)
    end
  end

  describe "#due_date_sort_key" do
    let(:event_date) { Date.new(2026, 12, 1) }
    let(:event)      { create(:event, event_date: event_date) }
    let(:supplier)   { create(:event_supplier, :booked, event: event, booked_at: Time.zone.local(2026, 6, 1)) }

    it "orders terms chronologically regardless of insertion order" do
      balance     = create(:payment_term, payable: supplier, description: "Balance", offset_value: 7,
                                          offset_unit: :days, offset_direction: :after, anchor: :event_date)
      reservation = create(:payment_term, payable: supplier, description: "Reservation", offset_value: 6,
                                          offset_unit: :months, offset_direction: :before, anchor: :event_date)
      override    = create(:payment_term, payable: supplier, description: "Second", due_date: Date.new(2026, 11, 1))

      sorted = [ balance, reservation, override ].sort_by(&:due_date_sort_key)

      expect(sorted.map(&:description)).to eq([ "Reservation", "Second", "Balance" ])
    end

    it "sorts a booked_date anchored term against a date override without raising" do
      booked_anchored = create(:payment_term, payable: supplier, description: "On booking", offset_value: 0,
                                              offset_unit: :days, offset_direction: :after, anchor: :booked_date)
      later           = create(:payment_term, payable: supplier, description: "Later", due_date: event_date)

      sorted = [ later, booked_anchored ].sort_by(&:due_date_sort_key)

      expect(sorted.map(&:description)).to eq([ "On booking", "Later" ])
    end

    it "places terms with no resolvable due date last" do
      undated = create(:payment_term, payable: create(:event_supplier, event: create(:event, event_date: nil)),
                                      description: "Undated", anchor: :event_date)
      dated   = create(:payment_term, payable: supplier, description: "Dated", due_date: event_date)

      sorted = [ undated, dated ].sort_by(&:due_date_sort_key)

      expect(sorted.map(&:description)).to eq([ "Dated", "Undated" ])
    end

    it "falls back to position when two terms share a due date" do
      first  = create(:payment_term, payable: supplier, description: "First", due_date: event_date)
      second = create(:payment_term, payable: supplier, description: "Second", due_date: event_date)

      sorted = [ second, first ].sort_by(&:due_date_sort_key)

      expect(sorted.map(&:description)).to eq([ "First", "Second" ])
    end
  end

  describe "#absolute_amount" do
    let(:supplier) { create(:event_supplier, actual_cost: 10_000) }

    it "returns percentage of payable total based on percentage column" do
      term = build(:payment_term, payable: supplier, amount_type: :percentage, percentage: 25, amount_value: 1)
      expect(term.absolute_amount).to eq(2_500)
    end

    it "returns fixed amount as-is" do
      term = build(:payment_term, payable: supplier, amount_type: :fixed, amount_value: 1_234.56, percentage: nil)
      expect(term.absolute_amount).to eq(1_234.56)
    end

    it "returns 0 for percentage when total is 0" do
      supplier_no_cost = create(:event_supplier, actual_cost: nil)
      term = build(:payment_term, payable: supplier_no_cost, amount_type: :percentage, percentage: 50)
      expect(term.absolute_amount).to eq(0)
    end

    it "returns nil for percentage when percentage is blank" do
      term = build(:payment_term, payable: supplier, amount_type: :percentage, percentage: nil)
      expect(term.absolute_amount).to be_nil
    end
  end

  describe "payment helpers" do
    let(:supplier) { create(:event_supplier, actual_cost: 10_000) }
    let(:term)     { create(:payment_term, payable: supplier, amount_type: :percentage, percentage: 50, amount_value: 5000) }

    describe "#paid_amount" do
      it "is zero when there are no payments" do
        expect(term.paid_amount).to eq(0)
      end

      it "sums the amounts of associated payments" do
        create(:remittance, payable: supplier, payment_term: term, amount: 1000)
        create(:remittance, payable: supplier, payment_term: term, amount: 500.50)
        expect(term.paid_amount).to eq(1500.50)
      end
    end

    describe "#remaining_amount" do
      it "is the absolute_amount minus the paid_amount" do
        create(:remittance, payable: supplier, payment_term: term, amount: 1500)
        expect(term.remaining_amount).to eq(3500)
      end

      it "returns nil when absolute_amount is blank" do
        no_cost  = create(:event_supplier, actual_cost: nil)
        pct_term = build(:payment_term, payable: no_cost, amount_type: :percentage, percentage: nil)
        expect(pct_term.remaining_amount).to be_nil
      end
    end

    describe "#payment_status" do
      it "is :unpaid when no payments exist" do
        expect(term.payment_status).to eq(:unpaid)
      end

      it "is :partial when paid less than the absolute amount" do
        create(:remittance, payable: supplier, payment_term: term, amount: 1000)
        expect(term.payment_status).to eq(:partial)
      end

      it "is :paid when paid equals the absolute amount" do
        create(:remittance, payable: supplier, payment_term: term, amount: 5000)
        expect(term.payment_status).to eq(:paid)
      end

      it "is :paid when overpaid" do
        create(:remittance, payable: supplier, payment_term: term, amount: 6000)
        expect(term.payment_status).to eq(:paid)
      end

      it "is :partial when the total is unknown but payments exist" do
        no_cost  = create(:event_supplier, actual_cost: nil)
        pct_term = create(:payment_term, payable: no_cost, amount_type: :percentage, percentage: 50, amount_value: 1)
        create(:remittance, payable: no_cost, payment_term: pct_term, amount: 100)
        expect(pct_term.payment_status).to eq(:partial)
      end
    end
  end

  describe "destroying" do
    it "destroys associated payments" do
      supplier = create(:event_supplier, actual_cost: 1000)
      term     = create(:payment_term, payable: supplier)
      create(:remittance, payable: supplier, payment_term: term, amount: 100)
      expect { term.destroy }.to change(Remittance, :count).by(-1)
    end
  end
end
