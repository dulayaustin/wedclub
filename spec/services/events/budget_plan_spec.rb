require "rails_helper"

RSpec.describe Events::BudgetPlan do
  let(:account) { create(:account, currency: "PHP") }
  let(:event)   { create(:event, account: account, total_budget: 500_000) }

  subject(:plan) { described_class.new(event: event, status: status).call }

  let(:status) { Events::PayableStatusFilter::ALL_STATUSES }

  def venue_line(name)    = plan.venues.lines.find { |line| line.name == name }
  def supplier_line(name) = plan.suppliers.lines.find { |line| line.name == name }

  describe "line headings" do
    it "labels venue lines by role and supplier lines by category" do
      expect(plan.venues.line_heading).to eq("Role")
      expect(plan.suppliers.line_heading).to eq("Category")
    end
  end

  describe "venue lines" do
    it "rolls the matching venue's actual cost into its budget line" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:event_venue, event: event, role: :ceremony, status: :booked, booked_at: Time.current, actual_cost: 90_000)

      line = venue_line("Ceremony venue")

      expect(line.allocated).to eq(100_000)
      expect(line.actual).to eq(90_000)
      expect(line.variance).to eq(10_000)
      expect(line).to be_budgeted
      expect(line).not_to be_over_budget
    end

    it "flags a line whose actual cost exceeds its allocation" do
      create(:budget_item, event: event, venue_role: :reception, allocated_cost: 50_000)
      create(:event_venue, event: event, role: :reception, actual_cost: 75_000)

      expect(venue_line("Reception venue")).to be_over_budget
      expect(venue_line("Reception venue").variance).to eq(-25_000)
    end

    it "reports a venue with no budget line as unbudgeted" do
      create(:event_venue, event: event, role: :ceremony, actual_cost: 40_000)

      line = venue_line("Ceremony venue")

      expect(line).not_to be_budgeted
      expect(line.allocated).to eq(0)
      expect(line.actual).to eq(40_000)
    end

    it "does not flag an unbudgeted line as over budget" do
      create(:event_venue, event: event, role: :ceremony, actual_cost: 40_000)

      line = venue_line("Ceremony venue")

      expect(line).not_to be_over_budget
      expect(line.variance).to eq(-40_000)
    end

    it "keeps a budget line with no venue booked yet" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)

      line = venue_line("Ceremony venue")

      expect(line.allocated).to eq(100_000)
      expect(line.actual).to eq(0)
    end
  end

  describe "supplier lines" do
    let(:photography) { create(:supplier_category, event: event, name: "Photography") }

    it "sums every supplier in the budgeted category" do
      create(:budget_item, event: event, venue_role: nil, supplier_category: photography, allocated_cost: 80_000)
      create(:event_supplier, event: event, supplier_category: photography, actual_cost: 30_000)
      create(:event_supplier, event: event, supplier_category: photography, actual_cost: 25_000)

      line = supplier_line("Photography")

      expect(line.allocated).to eq(80_000)
      expect(line.actual).to eq(55_000)
    end

    it "reports a supplier in an unbudgeted category as unbudgeted" do
      create(:event_supplier, event: event, supplier_category: photography, actual_cost: 12_000)

      line = supplier_line("Photography")

      expect(line).not_to be_budgeted
      expect(line.allocated).to eq(0)
      expect(line.actual).to eq(12_000)
    end

    it "collapses suppliers with no category into one Uncategorized line" do
      create(:event_supplier, event: event, supplier_category: nil, actual_cost: 5_000)
      create(:event_supplier, event: event, supplier_category: nil, actual_cost: 3_000)

      lines = plan.suppliers.lines.select { |line| line.name == "Uncategorized" }

      expect(lines.size).to eq(1)
      expect(lines.first.actual).to eq(8_000)
    end

    it "sums remittances into paid" do
      supplier = create(:event_supplier, event: event, supplier_category: photography, actual_cost: 30_000)
      create(:remittance, payable: supplier, amount: 10_000)
      create(:remittance, payable: supplier, amount: 5_000)

      expect(supplier_line("Photography").paid).to eq(15_000)
    end
  end

  describe "cancelled records" do
    it "excludes cancelled venues and suppliers from actuals" do
      photography = create(:supplier_category, event: event, name: "Photography")
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:event_venue, event: event, role: :ceremony, status: :cancelled, actual_cost: 90_000)
      create(:event_supplier, event: event, supplier_category: photography, status: :cancelled, actual_cost: 20_000)

      expect(venue_line("Ceremony venue").actual).to eq(0)
      expect(supplier_line("Photography")).to be_nil
      expect(plan.actual).to eq(0)
    end
  end

  describe "totals" do
    before do
      photography = create(:supplier_category, event: event, name: "Photography")
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:budget_item, event: event, venue_role: nil, supplier_category: photography, allocated_cost: 80_000)
      create(:event_venue, event: event, role: :ceremony, actual_cost: 120_000)
      create(:event_supplier, event: event, supplier_category: photography, actual_cost: 60_000)
    end

    it "aggregates allocation and spend across groups" do
      expect(plan.allocated).to eq(180_000)
      expect(plan.actual).to eq(180_000)
      expect(plan.variance).to eq(0)
    end

    it "measures allocation and spend against the total budget" do
      expect(plan.unallocated).to eq(320_000)
      expect(plan.remaining).to eq(320_000)
      expect(plan).not_to be_over_allocated
      expect(plan).not_to be_over_budget
    end

    it "reconciles its actual total with the financial report at the same filter" do
      report = Events::FinancialReport.new(event: event, status: status).call

      expect(plan.actual).to eq(report.actual_cost)
    end
  end

  describe "status filtering" do
    let(:photography) { create(:supplier_category, event: event, name: "Photography") }

    before do
      create(:budget_item, event: event, venue_role: nil, supplier_category: photography, allocated_cost: 90_000)
    end

    context "with the default booked filter" do
      let(:status) { Events::PayableStatusFilter::DEFAULT_STATUS }

      it "ignores shortlisted quotes so a category is not double counted" do
        create(:event_supplier, event: event, supplier_category: photography, actual_cost: 88_000)
        create(:event_supplier, event: event, supplier_category: photography, actual_cost: 92_000)
        create(:event_supplier, event: event, supplier_category: photography,
          status: :booked, booked_at: Time.current, actual_cost: 85_000)

        line = supplier_line("Photography")

        expect(line.actual).to eq(85_000)
        expect(line).not_to be_over_budget
      end

      it "reports no spend when nothing is booked yet" do
        create(:event_supplier, event: event, supplier_category: photography, actual_cost: 88_000)

        expect(supplier_line("Photography").actual).to eq(0)
        expect(supplier_line("Photography").allocated).to eq(90_000)
      end
    end

    context "with the prospective filter" do
      let(:status) { "prospective" }

      it "shows only the shortlisted quotes" do
        create(:event_supplier, event: event, supplier_category: photography, actual_cost: 88_000)
        create(:event_supplier, event: event, supplier_category: photography,
          status: :booked, booked_at: Time.current, actual_cost: 85_000)

        expect(supplier_line("Photography").actual).to eq(88_000)
      end
    end

    it "counts payables per status for the filter chrome" do
      create(:event_supplier, event: event, supplier_category: photography, actual_cost: 88_000)
      create(:event_supplier, event: event, supplier_category: photography,
        status: :booked, booked_at: Time.current, actual_cost: 85_000)
      create(:event_supplier, event: event, supplier_category: photography, status: :cancelled, actual_cost: 1)

      expect(plan.status_counts).to eq("booked" => 1, "prospective" => 1, "all" => 2)
    end
  end

  describe "without a total budget" do
    let(:event) { create(:event, account: account, total_budget: nil) }

    it "leaves the ceiling-relative figures nil" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)

      expect(plan.total_budget).to be_nil
      expect(plan.unallocated).to be_nil
      expect(plan.remaining).to be_nil
      expect(plan).not_to be_over_allocated
      expect(plan).not_to be_over_budget
    end
  end

  describe "over-allocation" do
    let(:event) { create(:event, account: account, total_budget: 50_000) }

    it "flags allocations that exceed the ceiling" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 90_000)

      expect(plan).to be_over_allocated
      expect(plan.unallocated).to eq(-40_000)
    end
  end

  describe "an event with nothing planned or booked" do
    it "reports an empty plan" do
      expect(plan).not_to be_any
      expect(plan.allocated).to eq(0)
      expect(plan.currency).to eq("PHP")
    end
  end
end
