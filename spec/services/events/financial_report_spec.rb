require "rails_helper"

RSpec.describe Events::FinancialReport do
  let(:account) { create(:account, currency: "PHP") }
  let(:event)   { create(:event, account: account) }

  def report(status: nil) = described_class.new(event: event, status: status).call

  describe "#call" do
    it "reports the account currency" do
      expect(report.currency).to eq("PHP")
    end

    context "with no payables" do
      it "has no groups with lines" do
        expect(report).not_to be_any
      end

      it "totals to zero" do
        expect(report.actual_cost).to be_zero
        expect(report.paid).to be_zero
        expect(report.unpaid).to be_zero
      end

      it "returns a zero paid_percentage rather than dividing by zero" do
        expect(report.paid_percentage).to be_zero
      end
    end

    context "scoping by status" do
      let!(:booked)      { create(:event_supplier, :booked, event: event, name: "Booked Supplier") }
      let!(:prospective) { create(:event_supplier, event: event, name: "Prospective Supplier") }
      let!(:cancelled)   { create(:event_supplier, :cancelled, event: event, name: "Cancelled Supplier") }

      it "includes booked and prospective suppliers" do
        expect(report.suppliers.lines.map(&:name)).to include("Booked Supplier", "Prospective Supplier")
      end

      it "excludes cancelled suppliers" do
        expect(report.suppliers.lines.map(&:name)).not_to include("Cancelled Supplier")
      end

      it "orders booked ahead of prospective" do
        expect(report.suppliers.lines.map(&:status)).to eq(%w[booked prospective])
      end

      it "excludes cancelled venues" do
        create(:event_venue, :cancelled, event: event, role: :ceremony)
        expect(report.venues.lines).to be_empty
      end
    end

    context "filtering by status" do
      let!(:booked) do
        create(:event_supplier, :booked, event: event, name: "Booked Supplier", actual_cost: 10_000)
      end

      let!(:prospective) do
        create(:event_supplier, event: event, name: "Prospective Supplier", actual_cost: 4_000)
      end

      before { create(:event_supplier, :cancelled, event: event, name: "Cancelled Supplier") }

      it "returns only booked payables when filtered to booked" do
        expect(report(status: "booked").suppliers.lines.map(&:name)).to eq([ "Booked Supplier" ])
      end

      it "returns only prospective payables when filtered to prospective" do
        expect(report(status: "prospective").suppliers.lines.map(&:name)).to eq([ "Prospective Supplier" ])
      end

      it "recalculates totals to match the filter" do
        expect(report(status: "booked").actual_cost).to eq(10_000)
      end

      it "ignores an unknown status and returns everything" do
        expect(report(status: "bogus").suppliers.lines.size).to eq(2)
      end

      it "counts each filter option, ignoring cancelled records" do
        expect(report.status_counts).to eq("booked" => 1, "prospective" => 1, "all" => 2)
      end

      it "keeps the counts unfiltered so the filter links stay stable" do
        expect(report(status: "booked").status_counts).to eq("booked" => 1, "prospective" => 1, "all" => 2)
      end
    end

    context "amounts" do
      let!(:supplier) { create(:event_supplier, :booked, event: event, actual_cost: 20_000) }

      before do
        create(:remittance, payable: supplier, amount: 5_000, paid_at: Date.new(2026, 6, 12))
        create(:remittance, payable: supplier, amount: 3_000, paid_at: Date.new(2026, 7, 3))
      end

      it "sums the remittances into paid" do
        expect(report.suppliers.lines.first.paid).to eq(8_000)
      end

      it "computes unpaid as actual_cost minus paid" do
        expect(report.suppliers.lines.first.unpaid).to eq(12_000)
      end

      it "lists the payments oldest first" do
        expect(report.suppliers.lines.first.payments.map(&:paid_at))
          .to eq([ Date.new(2026, 6, 12), Date.new(2026, 7, 3) ])
      end

      it "reports the payment progress percentage" do
        expect(report.paid_percentage).to eq(40)
      end
    end

    context "when the payable has no actual_cost" do
      let!(:supplier) { create(:event_supplier, event: event, actual_cost: nil) }

      it "treats the cost as zero" do
        expect(report.suppliers.lines.first.actual_cost).to be_zero
      end

      it "returns an empty payments list" do
        expect(report.suppliers.lines.first.payments).to be_empty
      end
    end

    context "when a payable is overpaid" do
      let!(:supplier) { create(:event_supplier, :booked, event: event, actual_cost: 1_000) }

      before { create(:remittance, payable: supplier, amount: 1_500) }

      it "reports a negative unpaid amount" do
        expect(report.suppliers.lines.first.unpaid).to eq(-500)
      end

      it "flags the line as overpaid" do
        expect(report.suppliers.lines.first).to be_overpaid
      end

      it "clamps paid_percentage to 100" do
        expect(report.paid_percentage).to eq(100)
      end
    end

    context "line details" do
      let(:category) { create(:supplier_category, event: event, name: "Heirloom Florals") }

      it "uses the venue role as the subtitle" do
        create(:event_venue, :booked, event: event, role: :reception)
        expect(report.venues.lines.first.subtitle).to eq("Reception")
      end

      it "uses the supplier category name as the subtitle" do
        create(:event_supplier, :booked, event: event, supplier_category: category)
        expect(report.suppliers.lines.first.subtitle).to eq("Heirloom Florals")
      end

      it "leaves the subtitle nil for an uncategorized supplier" do
        create(:event_supplier, :booked, event: event, supplier_category: nil)
        expect(report.suppliers.lines.first.subtitle).to be_nil
      end
    end

    context "totals across groups" do
      before do
        venue = create(:event_venue, :booked, event: event, role: :ceremony, actual_cost: 50_000)
        create(:remittance, payable: venue, amount: 10_000)

        supplier = create(:event_supplier, :booked, event: event, actual_cost: 20_000)
        create(:remittance, payable: supplier, amount: 5_000)
      end

      it "sums group totals" do
        expect(report.venues.actual_cost).to eq(50_000)
        expect(report.suppliers.actual_cost).to eq(20_000)
      end

      it "sums snapshot totals across venues and suppliers" do
        expect(report.actual_cost).to eq(70_000)
        expect(report.paid).to eq(15_000)
        expect(report.unpaid).to eq(55_000)
      end
    end

    it "excludes payables belonging to another event" do
      other_event = create(:event, account: account)
      create(:event_supplier, :booked, event: other_event, name: "Other Event Supplier")

      expect(report.suppliers.lines).to be_empty
    end
  end
end
